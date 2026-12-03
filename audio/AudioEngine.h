#pragma once

#include "audio/Decoder.h"

#include <QAudioDevice>
#include <QAudioFormat>
#include <QObject>

#include <atomic>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <thread>

class QAudioSink;
class QMediaDevices;
class PcmStream;

/// Owns the audio output. A worker thread decodes the current file, and the
/// next one ahead of time, into bounded float PCM buffers; QAudioSink pulls
/// from them through PcmStream.
///
/// - Gapless: when the current song's buffer runs out, the next song continues
///   in the same audio callback, with no silence in between.
/// - Crossfade: over the last `crossfadeMs` of a song, it fades out while the
///   next song fades in (equal-power curve, so loudness stays even).
/// - Everything is decoded to interleaved stereo float at the device rate, and
///   converted to 16-bit at the very end if the device needs it.
class AudioEngine : public QObject
{
    Q_OBJECT
public:
    explicit AudioEngine(QObject *parent = nullptr);
    ~AudioEngine() override;

    /// Loads `path` as the current song (paused). Clears the preloaded next song.
    bool load(const QString &path);
    /// The song to play after the current one ("" = none), preloaded for
    /// gapless playback and crossfade.
    void setNext(const QString &path);
    void play();
    void pause();
    void stop();
    void seek(qint64 ms);

    void setVolume(qreal linear);        ///< 0..1
    void setCrossfadeMs(int ms);         ///< 0 = gapless, no fade
    /// Device id ("" = follow the system default). Falls back to the default if
    /// the device isn't connected, and switches back when it returns.
    void setPreferredDevice(const QByteArray &id);

    bool isPlaying() const { return m_playing; }
    qint64 positionMs() const;
    qint64 durationMs() const;

signals:
    /// The preloaded next song took over (gapless or after a crossfade).
    void advanced();
    /// The current song ended and there was no next song.
    void finished();
    void errorOccurred(const QString &message);

private:
    friend class PcmStream;

    struct Slot
    {
        Decoder decoder;
        QString path;
        QByteArray buffer; ///< interleaved stereo float
        qsizetype readOffset = 0;
        bool open = false;
        bool eof = false;
        bool retired = false; ///< finished song, waiting for the thread to close it
        quint64 epoch = 0;    ///< bumped on seek/reopen; stale decoded chunks are dropped
        qint64 durationMs = 0;
        qsizetype bufferedFrames() const { return (buffer.size() - readOffset) / qsizetype(sizeof(float) * 2); }
        void reset()
        {
            decoder.close();
            path.clear();
            buffer.clear();
            readOffset = 0;
            open = eof = retired = false;
            durationMs = 0;
            ++epoch;
        }
    };

    qint64 readPcm(char *data, qint64 maxSize);
    void decodeLoop();
    void startDecoder();
    void stopDecoder();
    void setupOutput();
    void updateDevice();
    void emitQueued(void (AudioEngine::*signal)());

    QMediaDevices *m_devices = nullptr;
    QByteArray m_preferredId;
    QAudioDevice m_device;
    QAudioFormat m_format;
    bool m_int16Output = false;
    int m_bytesPerFrame = 8;
    QAudioSink *m_sink = nullptr;
    PcmStream *m_stream = nullptr;
    qreal m_volume = 1.0;

    std::thread m_thread;
    mutable std::mutex m_mutex;
    std::condition_variable m_cv;

    // Guarded by m_mutex
    std::unique_ptr<Slot> m_cur;
    std::unique_ptr<Slot> m_next;
    QString m_nextRequest;
    bool m_quit = false;
    bool m_seekPending = false;
    qint64 m_seekTarget = 0;
    bool m_finishedSent = false;
    bool m_fading = false;
    qsizetype m_fadeTotal = 0;      ///< frames of the current song the fade spans
    qsizetype m_nextConsumed = 0;   ///< frames of the next song already played (fading in)
    qint64 m_framesPlayed = 0;
    std::atomic<int> m_crossfadeMs{0};

    bool m_playing = false;
    bool m_loaded = false;
};
