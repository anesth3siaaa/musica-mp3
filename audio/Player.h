#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantList>

class AudioEngine;

/// QML-facing playback controller: owns the play queue and drives AudioEngine.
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
    /// Play queue: list of track maps, and the index of the current one (-1 = none).
    Q_PROPERTY(QVariantList queue READ queue NOTIFY queueChanged)
    Q_PROPERTY(int currentIndex READ currentIndex NOTIFY currentChanged)

    // Audio settings (options › audio), saved between runs.
    /// Player-bar volume slider, 0..1, as a fraction of globalVolume.
    Q_PROPERTY(qreal volume READ volume WRITE setVolume NOTIFY volumeChanged)
    /// "global app volume" (options › audio), 0.1..1 (1 = the file's full level).
    /// The sound level is globalVolume × volume, on a perceptual scale, so
    /// changing it scales everything and leaves the player-bar slider in place.
    Q_PROPERTY(qreal globalVolume READ globalVolume WRITE setGlobalVolume NOTIFY volumeChanged)
    Q_PROPERTY(bool crossfade READ crossfade WRITE setCrossfade NOTIFY crossfadeChanged)
    Q_PROPERTY(qreal crossfadeSeconds READ crossfadeSeconds WRITE setCrossfadeSeconds NOTIFY crossfadeChanged)
    /// [{ id, name }]; the first entry (id "") follows the system default.
    Q_PROPERTY(QVariantList outputDevices READ outputDevices NOTIFY outputDevicesChanged)
    Q_PROPERTY(QString outputDevice READ outputDevice WRITE setOutputDevice NOTIFY outputDevicesChanged)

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
    QVariantList queue() const { return m_queue; }
    int currentIndex() const { return m_index; }

    qreal volume() const { return m_volume; }
    void setVolume(qreal v);
    qreal globalVolume() const { return m_globalVolume; }
    void setGlobalVolume(qreal v);
    bool crossfade() const { return m_crossfade; }
    void setCrossfade(bool on);
    qreal crossfadeSeconds() const { return m_crossfadeSeconds; }
    void setCrossfadeSeconds(qreal s);
    QVariantList outputDevices() const;
    QString outputDevice() const { return m_outputDevice; }
    void setOutputDevice(const QString &id);

    /// tracks: list of { path, title, artist, album } maps (see Library::tracksForAlbum)
    Q_INVOKABLE void playTracks(const QVariantList &tracks, int startIndex = 0);
    Q_INVOKABLE void playNext(const QVariantList &tracks);   ///< insert right after the current song
    Q_INVOKABLE void addToQueue(const QVariantList &tracks); ///< append to the end
    Q_INVOKABLE void jumpTo(int index);
    Q_INVOKABLE void removeAt(int index);
    Q_INVOKABLE void clearUpcoming();
    Q_INVOKABLE void toggle();
    Q_INVOKABLE void next();
    Q_INVOKABLE void previous();
    Q_INVOKABLE void seekFraction(qreal fraction);
    Q_INVOKABLE void seekBy(qint64 ms);
    /// Mutes, or restores the volume from before muting.
    Q_INVOKABLE void toggleMute();

signals:
    void playingChanged();
    void currentChanged();
    void positionChanged();
    void queueChanged();
    void volumeChanged();
    void crossfadeChanged();
    void outputDevicesChanged();
    /// Emitted by playNext/addToQueue, for UI feedback.
    void queued(int count, bool next);

private:
    void playIndex(int index, bool autoplay = true);
    void startQueuePaused(const QVariantList &tracks);
    void stopAll();
    void updateNext();
    void applyVolume();
    void applyCrossfade();

    AudioEngine *m_engine;
    QTimer m_positionTimer;
    QVariantList m_queue;
    int m_index = -1;

    qreal m_volume = 1.0;
    qreal m_globalVolume = 1.0;
    qreal m_unmutedVolume = 0;
    bool m_crossfade = false;
    qreal m_crossfadeSeconds = 2.0;
    QString m_outputDevice;
};
