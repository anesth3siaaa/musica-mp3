#include "library/TagReader.h"

#include <QDateTime>
#include <QFileInfo>
#include <QLocale>
#include <QSet>
#include <QVariantList>

extern "C" {
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/channel_layout.h>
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

namespace {

QVariantMap row(const QString &key, const QString &value)
{
    return {{QStringLiteral("key"), key}, {QStringLiteral("value"), value}};
}

QString formatDuration(qint64 ms)
{
    const qint64 s = (ms + 500) / 1000;
    const QString mmss = QStringLiteral("%1:%2").arg(s / 60 % 60).arg(s % 60, 2, 10, QLatin1Char('0'));
    if (s < 3600)
        return mmss;
    return QStringLiteral("%1:%2").arg(s / 3600).arg(mmss.rightJustified(5, QLatin1Char('0')));
}

} // namespace

QVariantMap describe(const QString &path)
{
    AVFormatContext *fmt = nullptr;
    const QByteArray p = path.toUtf8();
    if (avformat_open_input(&fmt, p.constData(), nullptr, nullptr) < 0)
        return {};
    avformat_find_stream_info(fmt, nullptr);
    const int audioIdx = av_find_best_stream(fmt, AVMEDIA_TYPE_AUDIO, -1, -1, nullptr, 0);
    AVStream *audio = audioIdx >= 0 ? fmt->streams[audioIdx] : nullptr;

    // Tags: container tags, then the audio stream's (Ogg/Opus keep them there).
    // Container bookkeeping that isn't really a tag is left out.
    static const QSet<QString> skip = {QStringLiteral("duration"), QStringLiteral("handler_name"),
                                       QStringLiteral("vendor_id"), QStringLiteral("encoder")};
    QVariantList tags;
    QSet<QString> seen;
    for (AVDictionary *dict : {fmt->metadata, audio ? audio->metadata : nullptr}) {
        const AVDictionaryEntry *e = nullptr;
        while ((e = av_dict_get(dict, "", e, AV_DICT_IGNORE_SUFFIX))) {
            const QString key = QString::fromUtf8(e->key).toLower();
            if (skip.contains(key) || seen.contains(key))
                continue;
            seen.insert(key);
            tags.append(row(key, QString::fromUtf8(e->value).trimmed()));
        }
    }

    QVariantList audioRows;
    if (audio) {
        const AVCodecParameters *par = audio->codecpar;
        const AVCodecDescriptor *desc = avcodec_descriptor_get(par->codec_id);
        audioRows.append(row(QStringLiteral("codec"),
                             desc ? QString::fromUtf8(desc->long_name) : QStringLiteral("unknown")));
        audioRows.append(row(QStringLiteral("sample rate"), QStringLiteral("%1 Hz").arg(par->sample_rate)));

        char layout[64] = {};
        av_channel_layout_describe(&par->ch_layout, layout, sizeof(layout));
        audioRows.append(row(QStringLiteral("channels"),
                             QStringLiteral("%1 (%2)").arg(par->ch_layout.nb_channels).arg(QString::fromUtf8(layout))));
        if (par->bits_per_raw_sample > 0)
            audioRows.append(row(QStringLiteral("bit depth"), QStringLiteral("%1 bit").arg(par->bits_per_raw_sample)));

        // The container bitrate only describes the audio when there's no video track
        // (yt-dlp .mkv/.webm files carry one); otherwise leave the row out.
        bool hasVideo = false;
        for (unsigned i = 0; i < fmt->nb_streams; ++i)
            if (fmt->streams[i]->codecpar->codec_type == AVMEDIA_TYPE_VIDEO
                && !(fmt->streams[i]->disposition & AV_DISPOSITION_ATTACHED_PIC))
                hasVideo = true;
        const int64_t bitRate = par->bit_rate > 0 ? par->bit_rate : (hasVideo ? 0 : fmt->bit_rate);
        if (bitRate > 0)
            audioRows.append(row(QStringLiteral("bitrate"), QStringLiteral("%1 kbps").arg(bitRate / 1000)));

        qint64 ms = 0;
        if (audio->duration != AV_NOPTS_VALUE)
            ms = av_rescale_q(audio->duration, audio->time_base, AVRational{1, 1000});
        else if (fmt->duration != AV_NOPTS_VALUE)
            ms = fmt->duration / (AV_TIME_BASE / 1000);
        if (ms > 0)
            audioRows.append(row(QStringLiteral("length"), formatDuration(ms)));
    }

    bool hasCover = false;
    for (unsigned i = 0; i < fmt->nb_streams; ++i) {
        const AVStream *st = fmt->streams[i];
        const AVDictionaryEntry *mime = av_dict_get(st->metadata, "mimetype", nullptr, 0);
        if ((st->disposition & AV_DISPOSITION_ATTACHED_PIC)
            || (st->codecpar->codec_type == AVMEDIA_TYPE_ATTACHMENT && mime
                && QByteArray(mime->value).startsWith("image/")))
            hasCover = true;
    }

    const QFileInfo fi(path);
    QVariantList fileRows;
    fileRows.append(row(QStringLiteral("path"), fi.absoluteFilePath()));
    fileRows.append(row(QStringLiteral("container"), QString::fromUtf8(fmt->iformat->long_name)));
    fileRows.append(row(QStringLiteral("size"), QLocale().formattedDataSize(fi.size())));
    fileRows.append(row(QStringLiteral("modified"),
                        QLocale().toString(fi.lastModified(), QLocale::ShortFormat)));
    fileRows.append(row(QStringLiteral("cover art"), hasCover ? QStringLiteral("embedded")
                                                              : QStringLiteral("none")));

    avformat_close_input(&fmt);

    auto section = [](const QString &title, const QVariantList &rows) {
        return QVariantMap{{QStringLiteral("title"), title}, {QStringLiteral("rows"), rows}};
    };
    QVariantList sections;
    sections.append(section(QStringLiteral("tags"),
                            tags.isEmpty() ? QVariantList{row(QStringLiteral("—"), QStringLiteral("no tags"))}
                                           : tags));
    sections.append(section(QStringLiteral("audio"), audioRows));
    sections.append(section(QStringLiteral("file"), fileRows));
    return {{QStringLiteral("sections"), sections}};
}

} // namespace TagReader
