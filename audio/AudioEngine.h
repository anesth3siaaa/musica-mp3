#pragma once

#include "audio/Decoder.h"

#include <QAudioFormat>
#include <QObject>

#include <atomic>
#include <condition_variable>
#include <mutex>
#include <thread>

class QAudioSink;
class PcmStream;

// Owns the audio output. A worker thread decodes the current file into a
// bounded PCM buffer; QAudioSink pulls from that buffer through PcmStream.
// The output format is fixed for the whole session, so later steps
// (gapless, crossfade, EQ) can operate on one PCM format.
class AudioEngine : public QObject
{
    Q_OBJECT
public:
    explicit AudioEngine(QObject *parent = nullptr);
    ~AudioEngine() override;

    bool load(const QString &path);
    void play();
    void pause();
    void stop();
    void seek(qint64 ms);

    bool isPlaying() const { return m_playing; }
    qint64 positionMs() const;
    qint64 durationMs() const { return m_durationMs; }

signals:
    void finished();
    void errorOccurred(const QString &message);

private:
    friend class PcmStream;
    qint64 readPcm(char *data, qint64 maxSize);
    void decodeLoop();
    void stopDecoder();
    qsizetype bufferedLocked() const { return m_buffer.size() - m_readOffset; }

    QAudioFormat m_format;
    AVSampleFormat m_avFormat = AV_SAMPLE_FMT_FLT;
    int m_bytesPerFrame = 8;
    QAudioSink *m_sink = nullptr;
    PcmStream *m_stream = nullptr;

    Decoder m_decoder;
    std::thread m_thread;
    mutable std::mutex m_mutex;
    std::condition_variable m_cv;

    // Guarded by m_mutex
    QByteArray m_buffer;
    qsizetype m_readOffset = 0;
    bool m_quit = false;
    bool m_eof = false;
    bool m_seekPending = false;
    qint64 m_seekTarget = 0;
    bool m_finishedSent = false;

    std::atomic<qint64> m_framesPlayed{0};
    qint64 m_durationMs = 0;
    bool m_playing = false;
    bool m_loaded = false;
};
