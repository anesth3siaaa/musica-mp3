#pragma once

#include <QAbstractItemModel>
#include <QFutureWatcher>
#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QVariantList>

class AlbumModel;

// QML-facing library: watched folders, background scanning, album browsing.
class Library : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QAbstractItemModel *albums READ albums CONSTANT)
    Q_PROPERTY(QStringList folders READ folders NOTIFY foldersChanged)
    Q_PROPERTY(bool scanning READ isScanning NOTIFY scanningChanged)

public:
    explicit Library(QObject *parent = nullptr);
    ~Library() override;

    QAbstractItemModel *albums() const;
    QStringList folders() const { return m_folders; }
    bool isScanning() const { return m_watcher.isRunning(); }

    Q_INVOKABLE void addFolder(const QUrl &folder);
    Q_INVOKABLE void rescan();
    // Returns [{ path, title, artist }] in disc/track order, ready for Player.playTracks().
    Q_INVOKABLE QVariantList tracksForAlbum(const QString &albumKey) const;

signals:
    void foldersChanged();
    void scanningChanged();

private:
    void loadFolders();

    AlbumModel *m_albums;
    QStringList m_folders;
    QFutureWatcher<void> m_watcher;
    bool m_rescanQueued = false;
};
