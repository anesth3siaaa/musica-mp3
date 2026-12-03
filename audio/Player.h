#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantList>

class AudioEngine;

// QML-facing playback controller: owns the play queue and drives AudioEngine.
class Player : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool playing READ isPlaying NOTIFY playingChanged)
    Q_PROPERTY(bool hasTrack READ hasTrack NOTIFY currentChanged)
    Q_PROPERTY(QString title READ title NOTIFY currentChanged)
    Q_PROPERTY(QString artist READ artist NOTIFY currentChanged)
    Q_PROPERTY(QString album READ album NOTIFY currentChanged)
    Q_PROPERTY(QString currentPath READ currentPath NOTIFY currentChanged)
    Q_PROPERTY(qint64 position READ position NOTIFY positionChanged)
    Q_PROPERTY(qint64 duration READ duration NOTIFY currentChanged)

public:
    explicit Player(QObject *parent = nullptr);

    bool isPlaying() const;
    bool hasTrack() const { return m_index >= 0; }
    QString title() const;
    QString artist() const;
    QString album() const;
    QString currentPath() const;
    qint64 position() const;
    qint64 duration() const;

    // tracks: list of { path, title, artist, album } maps (see Library::tracksForAlbum)
    Q_INVOKABLE void playTracks(const QVariantList &tracks, int startIndex = 0);
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void next();
    Q_INVOKABLE void previous();
    Q_INVOKABLE void seekFraction(qreal fraction);

signals:
    void playingChanged();
    void currentChanged();
    void positionChanged();

private:
    void playIndex(int index);
    void stopAll();

    AudioEngine *m_engine;
    QTimer m_positionTimer;
    QVariantList m_queue;
    int m_index = -1;
};
