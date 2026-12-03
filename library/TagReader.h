#pragma once

#include <QByteArray>
#include <QString>
#include <QVariantMap>

struct TrackTags
{
    QString title;
    QString artist;
    QString album;
    QString albumArtist;
    int trackNo = 0;
    int discNo = 0;
    qint64 durationMs = 0;
    QByteArray coverData; ///< embedded picture, encoded (JPEG/PNG)
};

namespace TagReader {

/// Reads tags, duration and embedded cover with FFmpeg. Returns false if the
/// file isn't a readable audio file.
bool read(const QString &path, TrackTags &out);

/// Everything worth showing about a file, for the "show metadata" popup:
/// { sections: [ { title, rows: [ { key, value } ] } ] } with "tags", "audio"
/// and "file" sections. Empty map if the file can't be opened.
QVariantMap describe(const QString &path);

} // namespace TagReader
