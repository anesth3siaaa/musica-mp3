#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

class Library;

/// Playlists are .m3u8 files in the playlists folder (Library::playlistsFolder).
/// The files are the source of truth, so other players can read them and edits
/// made elsewhere show up here; nothing about playlists is stored in the database.
///
/// - Name = file name without extension; names are unique, ignoring case.
/// - Picture = an image beside the file with the same name ("late nights.jpg").
///   Without one, the grid shows a mosaic of the first four album covers.
/// - Paths are written relative to the playlist file. Songs that can't be found
///   are kept (shown as missing), since they may come back on the next scan.
class Playlists : public QObject
{
    Q_OBJECT
    /// [{ path, name, cover, mosaic: [url…], count, totalMs }], sorted by name.
    Q_PROPERTY(QVariantList list READ list NOTIFY listChanged)

public:
    explicit Playlists(Library *library, QObject *parent = nullptr);

    QVariantList list() const { return m_list; }

    /// { path, name, cover, mosaic, totalMs, missing,
    ///   tracks: [{ path, title, artist, album, durationMs, cover, missing }] }
    /// Empty map if the playlist doesn't exist.
    Q_INVOKABLE QVariantMap details(const QString &playlistPath) const;

    /// Returns "" if the name can be used for a new playlist (or for renaming
    /// `ignorePath`), otherwise a short reason to show the user.
    Q_INVOKABLE QString checkName(const QString &name, const QString &ignorePath = {}) const;

    // Each returns "" on success, otherwise an error message.
    Q_INVOKABLE QString create(const QString &name, const QVariantList &tracks = {},
                               const QUrl &picture = {});
    Q_INVOKABLE QString rename(const QString &playlistPath, const QString &newName);
    Q_INVOKABLE QString setPicture(const QString &playlistPath, const QUrl &picture);
    Q_INVOKABLE QString clearPicture(const QString &playlistPath);
    Q_INVOKABLE QString remove(const QString &playlistPath); ///< to the system trash

    /// How many of `tracks` are already in the playlist.
    Q_INVOKABLE int countDuplicates(const QString &playlistPath, const QVariantList &tracks) const;
    /// Appends tracks ([{ path, … }]); with skipDuplicates, leaves out songs
    /// already in the playlist. Returns the number added, or -1 on error.
    Q_INVOKABLE int addTracks(const QString &playlistPath, const QVariantList &tracks,
                              bool skipDuplicates = false);
    Q_INVOKABLE bool removeAt(const QString &playlistPath, int index);
    Q_INVOKABLE bool move(const QString &playlistPath, int from, int to);

    /// Path of the playlist with this name, or "".
    Q_INVOKABLE QString pathForName(const QString &name) const;

signals:
    void listChanged();
    /// A playlist was renamed, so pages showing it can follow the new path.
    void renamed(const QString &oldPath, const QString &newPath);
    /// For the "added N songs to …" pill.
    void added(const QString &name, int count);

private:
    struct Entry
    {
        QString location; ///< as written in the file (kept for missing songs)
        QString path;     ///< resolved absolute path ("" if not a local file)
        QString extTitle; ///< from \#EXTINF, used when the file can't be read
    };

    void reload();
    void scheduleReload();
    void updateWatcher();
    QList<Entry> readEntries(const QString &playlistPath) const;
    bool writeEntries(const QString &playlistPath, const QList<Entry> &entries) const;
    QVariantList resolveTracks(const QList<Entry> &entries) const;
    QString pictureFor(const QString &playlistPath) const;
    QStringList existingPictures(const QString &playlistPath) const;

    Library *m_library;
    QVariantList m_list;
    QFileSystemWatcher m_watcher;
    QTimer m_reloadTimer;
};
