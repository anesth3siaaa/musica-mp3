#include "audio/Decoder.h"

extern "C" {
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/channel_layout.h>
#include <libavutil/error.h>
#include <libswresample/swresample.h>
}

namespace {
QString avError(int code)
{
    char buf[AV_ERROR_MAX_STRING_SIZE] = {};
    av_strerror(code, buf, sizeof(buf));
    return QString::fromUtf8(buf);
}
} // namespace

Decoder::~Decoder()
{
    close();
}

bool Decoder::open(const QString &path, int outRate, int outChannels, AVSampleFormat outFormat)
{
    close();
    m_outRate = outRate;
    m_outChannels = outChannels;
    m_outFormat = outFormat;

    const QByteArray p = path.toUtf8();
    int r = avformat_open_input(&m_fmt, p.constData(), nullptr, nullptr);
    if (r < 0) {
        m_error = avError(r);
        m_fmt = nullptr;
        return false;
    }
    if ((r = avformat_find_stream_info(m_fmt, nullptr)) < 0) {
        m_error = avError(r);
        close();
        return false;
    }

    const AVCodec *codec = nullptr;
    m_stream = av_find_best_stream(m_fmt, AVMEDIA_TYPE_AUDIO, -1, -1, &codec, 0);
    if (m_stream < 0 || !codec) {
        m_error = QStringLiteral("no audio stream");
        close();
        return false;
    }

    AVStream *st = m_fmt->streams[m_stream];
    m_codec = avcodec_alloc_context3(codec);
    avcodec_parameters_to_context(m_codec, st->codecpar);
    if ((r = avcodec_open2(m_codec, codec, nullptr)) < 0) {
        m_error = avError(r);
        close();
        return false;
    }

    m_packet = av_packet_alloc();
    m_frame = av_frame_alloc();

    if (st->duration != AV_NOPTS_VALUE)
        m_durationMs = av_rescale_q(st->duration, st->time_base, AVRational{1, 1000});
    else if (m_fmt->duration != AV_NOPTS_VALUE)
        m_durationMs = m_fmt->duration / (AV_TIME_BASE / 1000);

    return true;
}

void Decoder::close()
{
    swr_free(&m_swr);
    av_frame_free(&m_frame);
    av_packet_free(&m_packet);
    avcodec_free_context(&m_codec);
    if (m_fmt)
        avformat_close_input(&m_fmt);
    m_stream = -1;
    m_flushing = false;
    m_durationMs = 0;
}

bool Decoder::decodeNext(QByteArray &out)
{
    if (!m_fmt)
        return false;

    for (;;) {
        int r = avcodec_receive_frame(m_codec, m_frame);
        if (r == 0) {
            const bool ok = convertFrame(out);
            av_frame_unref(m_frame);
            return ok;
        }
        if (r != AVERROR(EAGAIN))
            return false; // AVERROR_EOF or a real error

        if (m_flushing)
            return false;

        r = av_read_frame(m_fmt, m_packet);
        if (r < 0) {
            // End of file: drain the decoder.
            m_flushing = true;
            avcodec_send_packet(m_codec, nullptr);
            continue;
        }
        if (m_packet->stream_index == m_stream)
            avcodec_send_packet(m_codec, m_packet); // errors on a single packet are skipped
        av_packet_unref(m_packet);
    }
}

bool Decoder::convertFrame(QByteArray &out)
{
    if (!m_swr) {
        AVChannelLayout outLayout;
        av_channel_layout_default(&outLayout, m_outChannels);

        AVChannelLayout inLayout;
        if (m_frame->ch_layout.order == AV_CHANNEL_ORDER_UNSPEC)
            av_channel_layout_default(&inLayout, m_frame->ch_layout.nb_channels);
        else
            av_channel_layout_copy(&inLayout, &m_frame->ch_layout);

        int r = swr_alloc_set_opts2(&m_swr, &outLayout, m_outFormat, m_outRate, &inLayout,
                                    static_cast<AVSampleFormat>(m_frame->format),
                                    m_frame->sample_rate, 0, nullptr);
        av_channel_layout_uninit(&inLayout);
        av_channel_layout_uninit(&outLayout);
        if (r < 0 || swr_init(m_swr) < 0) {
            m_error = QStringLiteral("cannot initialise resampler");
            swr_free(&m_swr);
            return false;
        }
    }

    const int maxOut = swr_get_out_samples(m_swr, m_frame->nb_samples);
    if (maxOut <= 0)
        return true;
    const int bytesPerFrame = m_outChannels * av_get_bytes_per_sample(m_outFormat);
    const qsizetype offset = out.size();
    out.resize(offset + qsizetype(maxOut) * bytesPerFrame);

    auto *dst = reinterpret_cast<uint8_t *>(out.data() + offset);
    const int got = swr_convert(m_swr, &dst, maxOut,
                                const_cast<const uint8_t **>(m_frame->extended_data),
                                m_frame->nb_samples);
    if (got < 0) {
        out.resize(offset);
        return false;
    }
    out.resize(offset + qsizetype(got) * bytesPerFrame);
    return true;
}

bool Decoder::seek(qint64 ms)
{
    if (!m_fmt)
        return false;
    AVStream *st = m_fmt->streams[m_stream];
    const int64_t ts = av_rescale_q(ms, AVRational{1, 1000}, st->time_base);
    if (av_seek_frame(m_fmt, m_stream, ts, AVSEEK_FLAG_BACKWARD) < 0)
        return false;
    avcodec_flush_buffers(m_codec);
    swr_free(&m_swr); // drop resampler delay; recreated on next frame
    m_flushing = false;
    return true;
}
