#pragma once

#include <QAbstractItemModel>
#include <QFutureWatcher>
#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QVariantList>
#include <QVariantMap>

class AlbumModel;

/// QML-facing library: watched folders, background scanning, album browsing.
class Library : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QAbstractItemModel *albums READ albums CONSTANT)
    /// Custom folders (Figma: options > files > "Custom folders").
    Q_PROPERTY(QStringList folders READ folders NOTIFY foldersChanged)
    /// Default folders (Figma: options > files > "Default folders").
    Q_PROPERTY(QString albumsFolder READ albumsFolder NOTIFY foldersChanged)
    Q_PROPERTY(QString playlistsFolder READ playlistsFolder NOTIFY foldersChanged)
    Q_PROPERTY(bool scanning READ isScanning NOTIFY scanningChanged)

public:
    explicit Library(QObject *parent = nullptr);
    ~Library() override;

    QAbstractItemModel *albums() const;
    QStringList folders() const { return m_folders; }
    QString albumsFolder() const { return m_albumsFolder; }
    QString playlistsFolder() const;
    bool isScanning() const { return m_watcher.isRunning(); }

    Q_INVOKABLE void addFolder(const QUrl &folder);
    Q_INVOKABLE void removeFolder(const QString &path);
    Q_INVOKABLE void setAlbumsFolder(const QUrl &folder);
    Q_INVOKABLE void rescan();
    /// Returns [{ path, title, artist, album }] in disc/track order, ready for Player.playTracks().
    Q_INVOKABLE QVariantList tracksForAlbum(const QString &albumKey) const;
    /// Header info + tracks for the album page:
    /// { key, isSingle, title, artist, cover, totalMs,
    ///   tracks: [{ path, title, artist, album, durationMs, trackNo, cover }] }
    Q_INVOKABLE QVariantMap albumDetails(const QString &albumKey) const;
    /// All tags plus audio/file details of one file (see TagReader::describe).
    Q_INVOKABLE QVariantMap fileMetadata(const QString &path) const;

signals:
    void foldersChanged();
    void scanningChanged();

private:
    void loadFolders();
    QStringList scanRoots() const;

    AlbumModel *m_albums;
    QStringList m_folders;
    QString m_albumsFolder;
    QFutureWatcher<void> m_watcher;
    bool m_rescanQueued = false;
};
