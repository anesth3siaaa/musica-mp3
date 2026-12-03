#include "library/TagReader.h"

extern "C" {
#include <libavformat/avformat.h>
#include <libavutil/dict.h>
}

namespace {

QString tag(AVFormatContext *fmt, AVStream *audio, const char *key)
{
    // Containers like Ogg keep tags on the stream, others on the format.
    for (AVDictionary *dict : {fmt->metadata, audio ? audio->metadata : nullptr}) {
        if (!dict)
            continue;
        if (const AVDictionaryEntry *e = av_dict_get(dict, key, nullptr, 0))
            return QString::fromUtf8(e->value).trimmed();
    }
    return {};
}

int leadingNumber(const QString &s) // "3/12" -> 3
{
    return s.section(QLatin1Char('/'), 0, 0).trimmed().toInt();
}

} // namespace

namespace TagReader {

bool read(const QString &path, TrackTags &out)
{
    AVFormatContext *fmt = nullptr;
    const QByteArray p = path.toUtf8();
    if (avformat_open_input(&fmt, p.constData(), nullptr, nullptr) < 0)
        return false;
    if (avformat_find_stream_info(fmt, nullptr) < 0) {
        avformat_close_input(&fmt);
        return false;
    }

    const int audioIdx = av_find_best_stream(fmt, AVMEDIA_TYPE_AUDIO, -1, -1, nullptr, 0);
    if (audioIdx < 0) {
        avformat_close_input(&fmt);
        return false;
    }
    AVStream *audio = fmt->streams[audioIdx];

    out.title = tag(fmt, audio, "title");
    out.artist = tag(fmt, audio, "artist");
    out.album = tag(fmt, audio, "album");
    out.albumArtist = tag(fmt, audio, "album_artist");
    if (out.albumArtist.isEmpty())
        out.albumArtist = tag(fmt, audio, "albumartist");
    out.trackNo = leadingNumber(tag(fmt, audio, "track"));
    out.discNo = leadingNumber(tag(fmt, audio, "disc"));

    if (audio->duration != AV_NOPTS_VALUE)
        out.durationMs = av_rescale_q(audio->duration, audio->time_base, AVRational{1, 1000});
    else if (fmt->duration != AV_NOPTS_VALUE)
        out.durationMs = fmt->duration / (AV_TIME_BASE / 1000);

    for (unsigned i = 0; i < fmt->nb_streams; ++i) {
        AVStream *st = fmt->streams[i];
        if ((st->disposition & AV_DISPOSITION_ATTACHED_PIC) && st->attached_pic.size > 0) {
            out.coverData = QByteArray(reinterpret_cast<const char *>(st->attached_pic.data),
                                       st->attached_pic.size);
            break;
        }
    }

    // Matroska/WebM (e.g. yt-dlp --embed-thumbnail) stores the cover as a file
    // attachment instead: an attachment stream whose mimetype is an image.
    if (out.coverData.isEmpty()) {
        for (unsigned i = 0; i < fmt->nb_streams; ++i) {
            AVStream *st = fmt->streams[i];
            if (st->codecpar->codec_type != AVMEDIA_TYPE_ATTACHMENT || st->codecpar->extradata_size <= 0)
                continue;
            const AVDictionaryEntry *mime = av_dict_get(st->metadata, "mimetype", nullptr, 0);
            if (mime && QByteArray(mime->value).startsWith("image/")) {
                out.coverData = QByteArray(reinterpret_cast<const char *>(st->codecpar->extradata),
                                           st->codecpar->extradata_size);
                break;
            }
        }
    }

    avformat_close_input(&fmt);
    return true;
}

} // namespace TagReader
