#include "library/Library.h"

#include "library/AlbumModel.h"
#include "library/Database.h"
#include "library/TagReader.h"

#include <QCryptographicHash>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QRegularExpression>
#include <QSet>
#include <QSqlQuery>
#include <QStandardPaths>
#include <QtConcurrent>

namespace {

const QStringList kAudioPatterns = {
    QStringLiteral("*.mp3"), QStringLiteral("*.flac"), QStringLiteral("*.ogg"),
    QStringLiteral("*.oga"), QStringLiteral("*.opus"), QStringLiteral("*.m4a"),
    QStringLiteral("*.aac"), QStringLiteral("*.wav"),  QStringLiteral("*.aif"),
    QStringLiteral("*.aiff"), QStringLiteral("*.wma"), QStringLiteral("*.ape"),
    QStringLiteral("*.wv"),  QStringLiteral("*.mka"),  QStringLiteral("*.alac"),
    // Containers often used for downloaded audio (e.g. yt-dlp). Files without an
    // audio stream are rejected by TagReader.
    QStringLiteral("*.webm"), QStringLiteral("*.weba"), QStringLiteral("*.mp4"),
    QStringLiteral("*.m4b"), QStringLiteral("*.mpc"),  QStringLiteral("*.tta"),
    QStringLiteral("*.spx"), QStringLiteral("*.ac3"),  QStringLiteral("*.caf"),
};

// Title fallback from the file name, without a trailing yt-dlp style
// video id: "Floods [R5pr9lDaEyw]" -> "Floods".
QString titleFromFileName(const QFileInfo &fi)
{
    static const QRegularExpression videoId(QStringLiteral("\\s*\\[[A-Za-z0-9_-]{11}\\]$"));
    QString name = fi.completeBaseName();
    name.remove(videoId);
    return name.isEmpty() ? fi.completeBaseName() : name;
}

const QStringList kCoverNames = {
    QStringLiteral("cover.jpg"), QStringLiteral("cover.png"), QStringLiteral("folder.jpg"),
    QStringLiteral("folder.png"), QStringLiteral("front.jpg"), QStringLiteral("front.png"),
    QStringLiteral("album.jpg"), QStringLiteral("album.png"),
};

QString coverCacheDir()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation)
                        + QStringLiteral("/covers");
    QDir().mkpath(dir);
    return dir;
}

QString folderCover(const QString &dirPath)
{
    const QDir dir(dirPath);
    const QStringList entries = dir.entryList(QDir::Files);
    for (const QString &wanted : kCoverNames)
        for (const QString &e : entries)
            if (e.compare(wanted, Qt::CaseInsensitive) == 0)
                return dir.filePath(e);
    return {};
}

// Runs on a worker thread with its own DB connection.
void scanInto(QSqlDatabase db, const QStringList &folders)
{
    const QString cacheDir = coverCacheDir();

    QHash<QString, qint64> known; // path -> mtime
    {
        QSqlQuery q(db);
        q.exec(QStringLiteral("SELECT path, mtime FROM tracks"));
        while (q.next())
            known.insert(q.value(0).toString(), q.value(1).toLongLong());
    }

    db.transaction();
    QSqlQuery upsert(db);
    upsert.prepare(QStringLiteral(
        "INSERT INTO tracks (path, mtime, title, artist, album, album_artist, album_key,"
        "                    track_no, disc_no, duration_ms, cover_path)"
        " VALUES (?,?,?,?,?,?,?,?,?,?,?)"
        " ON CONFLICT(path) DO UPDATE SET mtime=excluded.mtime, title=excluded.title,"
        "   artist=excluded.artist, album=excluded.album, album_artist=excluded.album_artist,"
        "   album_key=excluded.album_key, track_no=excluded.track_no, disc_no=excluded.disc_no,"
        "   duration_ms=excluded.duration_ms, cover_path=excluded.cover_path"));

    QSet<QString> seen;
    QHash<QString, QString> dirCoverCache;
    for (const QString &folder : folders) {
        QDirIterator it(folder, kAudioPatterns, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QFileInfo fi(it.next());
            const QString path = fi.absoluteFilePath();
            seen.insert(path);
            const qint64 mtime = fi.lastModified().toSecsSinceEpoch();
            if (known.value(path, -1) == mtime)
                continue;

            TrackTags t;
            if (!TagReader::read(path, t))
                continue;

            const QString title = t.title.isEmpty() ? titleFromFileName(fi) : t.title;
            const QString artist = t.artist.isEmpty() ? QStringLiteral("Unknown artist") : t.artist;
            const QString album = t.album.isEmpty() ? QStringLiteral("Unknown album") : t.album;
            const QString albumArtist = t.albumArtist.isEmpty() ? artist : t.albumArtist;
            const QString albumKey = albumArtist.toLower() + QChar(0x1f) + album.toLower();

            QString coverPath;
            if (!t.coverData.isEmpty()) {
                const QByteArray hash = QCryptographicHash::hash(albumKey.toUtf8(),
                                                                 QCryptographicHash::Sha1).toHex();
                coverPath = cacheDir + QLatin1Char('/') + QString::fromLatin1(hash);
                if (!QFile::exists(coverPath)) {
                    QFile f(coverPath);
                    if (f.open(QIODevice::WriteOnly))
                        f.write(t.coverData);
                }
            } else {
                const QString dir = fi.absolutePath();
                auto c = dirCoverCache.constFind(dir);
                if (c == dirCoverCache.constEnd())
                    c = dirCoverCache.insert(dir, folderCover(dir));
                coverPath = *c;
            }

            upsert.addBindValue(path);
            upsert.addBindValue(mtime);
            upsert.addBindValue(title);
            upsert.addBindValue(artist);
            upsert.addBindValue(album);
            upsert.addBindValue(albumArtist);
            upsert.addBindValue(albumKey);
            upsert.addBindValue(t.trackNo);
            upsert.addBindValue(t.discNo);
            upsert.addBindValue(t.durationMs);
            upsert.addBindValue(coverPath);
            upsert.exec();
        }
    }

    // Drop tracks whose files are gone or no longer under a watched folder.
    QSqlQuery del(db);
    del.prepare(QStringLiteral("DELETE FROM tracks WHERE path = ?"));
    for (auto it = known.cbegin(); it != known.cend(); ++it) {
        if (!seen.contains(it.key())) {
            del.addBindValue(it.key());
            del.exec();
        }
    }
    db.commit();
}

void scanFolders(const QStringList &folders)
{
    // Pool threads vary between runs, and a connection may only be used from
    // the thread that created it, so make a fresh one per scan.
    const QString name = QStringLiteral("scanner");
    scanInto(Database::open(name), folders);
    QSqlDatabase::removeDatabase(name);
}

} // namespace

Library::Library(QObject *parent) : QObject(parent), m_albums(new AlbumModel(this))
{
    Database::open(QStringLiteral("main"));
    loadFolders();
    m_albums->reload();

    connect(&m_watcher, &QFutureWatcher<void>::finished, this, [this] {
        m_albums->reload();
        emit scanningChanged();
        if (m_rescanQueued) {
            m_rescanQueued = false;
            rescan();
        }
    });

    rescan();
}

Library::~Library()
{
    m_watcher.waitForFinished();
}

QAbstractItemModel *Library::albums() const
{
    return m_albums;
}

void Library::loadFolders()
{
    m_folders.clear();
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.exec(QStringLiteral("SELECT path FROM folders ORDER BY path"));
    while (q.next())
        m_folders.append(q.value(0).toString());
    emit foldersChanged();
}

void Library::addFolder(const QUrl &folder)
{
    const QString path = QDir::cleanPath(folder.toLocalFile());
    if (path.isEmpty() || !QFileInfo(path).isDir() || m_folders.contains(path))
        return;
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.prepare(QStringLiteral("INSERT OR IGNORE INTO folders (path) VALUES (?)"));
    q.addBindValue(path);
    q.exec();
    loadFolders();
    rescan();
}

void Library::rescan()
{
    if (m_watcher.isRunning()) {
        m_rescanQueued = true;
        return;
    }
    m_watcher.setFuture(QtConcurrent::run(scanFolders, m_folders));
    emit scanningChanged();
}

QVariantList Library::tracksForAlbum(const QString &albumKey) const
{
    QVariantList out;
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.prepare(QStringLiteral("SELECT path, title, artist FROM tracks WHERE album_key = ?"
                             " ORDER BY disc_no, track_no, path"));
    q.addBindValue(albumKey);
    q.exec();
    while (q.next())
        out.append(QVariantMap{{QStringLiteral("path"), q.value(0)},
                               {QStringLiteral("title"), q.value(1)},
                               {QStringLiteral("artist"), q.value(2)}});
    return out;
}
