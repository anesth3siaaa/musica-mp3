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
#include <QSettings>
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
    QStringLiteral("*.mkv"),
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
            // A song without an album tag is a "single": its own entry keyed by path,
            // so untagged downloads don't all collapse into one "Unknown album".
            const QString album = t.album;
            const QString albumArtist = t.albumArtist.isEmpty() ? artist : t.albumArtist;
            const QString albumKey = album.isEmpty()
                ? QStringLiteral("single") + QChar(0x1f) + path
                : albumArtist.toLower() + QChar(0x1f) + album.toLower();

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

namespace {

QString settingsKeyAlbumsFolder() { return QStringLiteral("library/albumsFolder"); }

bool isInside(const QString &path, const QString &folder)
{
    return path == folder || path.startsWith(folder + QLatin1Char('/'));
}

} // namespace

Library::Library(QObject *parent) : QObject(parent), m_albums(new AlbumModel(this))
{
    Database::open(QStringLiteral("main"));

    const QString defaultMusic =
        QDir::cleanPath(QStandardPaths::writableLocation(QStandardPaths::MusicLocation));
    m_albumsFolder = QSettings().value(settingsKeyAlbumsFolder(), defaultMusic).toString();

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

QString Library::playlistsFolder() const
{
    return m_albumsFolder.isEmpty() ? QString() : m_albumsFolder + QStringLiteral("/Playlists");
}

void Library::loadFolders()
{
    QSqlDatabase db = Database::open(QStringLiteral("main"));
    // A custom folder that is the default albums folder would just be listed twice.
    QSqlQuery del(db);
    del.prepare(QStringLiteral("DELETE FROM folders WHERE path = ?"));
    del.addBindValue(m_albumsFolder);
    del.exec();

    m_folders.clear();
    QSqlQuery q(db);
    q.exec(QStringLiteral("SELECT path FROM folders ORDER BY path"));
    while (q.next())
        m_folders.append(q.value(0).toString());
    emit foldersChanged();
}

QStringList Library::scanRoots() const
{
    // Default albums folder + custom folders, without folders nested in another root.
    QStringList candidates = m_folders;
    if (!m_albumsFolder.isEmpty() && QFileInfo(m_albumsFolder).isDir())
        candidates.prepend(m_albumsFolder);

    QStringList roots;
    for (const QString &c : candidates) {
        bool nested = false;
        for (const QString &other : candidates)
            if (other != c && isInside(c, other))
                nested = true;
        if (!nested && !roots.contains(c))
            roots.append(c);
    }
    return roots;
}

void Library::addFolder(const QUrl &folder)
{
    const QString path = QDir::cleanPath(folder.toLocalFile());
    if (path.isEmpty() || !QFileInfo(path).isDir() || m_folders.contains(path)
        || path == m_albumsFolder)
        return;
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.prepare(QStringLiteral("INSERT OR IGNORE INTO folders (path) VALUES (?)"));
    q.addBindValue(path);
    q.exec();
    loadFolders();
    rescan();
}

void Library::removeFolder(const QString &path)
{
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.prepare(QStringLiteral("DELETE FROM folders WHERE path = ?"));
    q.addBindValue(path);
    q.exec();
    loadFolders();
    rescan(); // drops the folder's tracks
}

void Library::setAlbumsFolder(const QUrl &folder)
{
    const QString path = QDir::cleanPath(folder.toLocalFile());
    if (path.isEmpty() || !QFileInfo(path).isDir() || path == m_albumsFolder)
        return;
    m_albumsFolder = path;
    QSettings().setValue(settingsKeyAlbumsFolder(), path);
    loadFolders();
    rescan();
}

void Library::rescan()
{
    if (m_watcher.isRunning()) {
        m_rescanQueued = true;
        return;
    }
    m_watcher.setFuture(QtConcurrent::run(scanFolders, scanRoots()));
    emit scanningChanged();
}

QVariantMap Library::albumDetails(const QString &albumKey) const
{
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.prepare(QStringLiteral("SELECT path, title, artist, album, album_artist, duration_ms,"
                             "       track_no, cover_path"
                             " FROM tracks WHERE album_key = ?"
                             " ORDER BY disc_no, track_no, path"));
    q.addBindValue(albumKey);
    q.exec();

    QVariantList tracks;
    QString album, albumArtist, cover;
    qint64 totalMs = 0;
    while (q.next()) {
        const qint64 ms = q.value(5).toLongLong();
        totalMs += ms;
        if (tracks.isEmpty()) {
            album = q.value(3).toString();
            albumArtist = q.value(4).toString();
        }
        if (cover.isEmpty())
            cover = q.value(7).toString();
        tracks.append(QVariantMap{{QStringLiteral("path"), q.value(0)},
                                  {QStringLiteral("title"), q.value(1)},
                                  {QStringLiteral("artist"), q.value(2)},
                                  {QStringLiteral("album"), q.value(3)},
                                  {QStringLiteral("durationMs"), ms},
                                  {QStringLiteral("trackNo"), q.value(6)}});
    }
    if (tracks.isEmpty())
        return {};

    // Every track carries the album cover, so the queue can show thumbnails.
    const QUrl coverUrl = cover.isEmpty() ? QUrl() : QUrl::fromLocalFile(cover);
    for (QVariant &t : tracks) {
        QVariantMap m = t.toMap();
        m.insert(QStringLiteral("cover"), coverUrl);
        t = m;
    }

    const bool single = album.isEmpty();
    return {
        {QStringLiteral("key"), albumKey},
        {QStringLiteral("isSingle"), single},
        {QStringLiteral("title"), single ? tracks.first().toMap().value(QStringLiteral("title")) : album},
        {QStringLiteral("artist"), albumArtist},
        {QStringLiteral("cover"), coverUrl},
        {QStringLiteral("totalMs"), totalMs},
        {QStringLiteral("tracks"), tracks},
    };
}

QVariantMap Library::fileMetadata(const QString &path) const
{
    return TagReader::describe(path);
}

QVariantList Library::tracksForAlbum(const QString &albumKey) const
{
    QVariantList out;
    QSqlQuery q(Database::open(QStringLiteral("main")));
    q.prepare(QStringLiteral("SELECT path, title, artist, album FROM tracks WHERE album_key = ?"
                             " ORDER BY disc_no, track_no, path"));
    q.addBindValue(albumKey);
    q.exec();
    while (q.next())
        out.append(QVariantMap{{QStringLiteral("path"), q.value(0)},
                               {QStringLiteral("title"), q.value(1)},
                               {QStringLiteral("artist"), q.value(2)},
                               {QStringLiteral("album"), q.value(3)}});
    return out;
}
