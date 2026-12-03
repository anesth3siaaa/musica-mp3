#include "audio/AudioEngine.h"

#include <QAudioDevice>
#include <algorithm>
#include <QAudioSink>
#include <QIODevice>
#include <QMediaDevices>

#include <cstring>

// Sequential device that the sink pulls PCM from.
class PcmStream : public QIODevice
{
public:
    explicit PcmStream(AudioEngine *engine) : QIODevice(engine), m_engine(engine) {}
    bool isSequential() const override { return true; }
    qint64 bytesAvailable() const override { return 1 << 20; } // always "ready": underruns are filled with silence

protected:
    qint64 readData(char *data, qint64 maxSize) override { return m_engine->readPcm(data, maxSize); }
    qint64 writeData(const char *, qint64) override { return -1; }

private:
    AudioEngine *m_engine;
};

AudioEngine::AudioEngine(QObject *parent) : QObject(parent)
{
    const QAudioDevice device = QMediaDevices::defaultAudioOutput();
    m_format = device.preferredFormat();
    if (m_format.sampleRate() <= 0)
        m_format.setSampleRate(48000);
    m_format.setChannelCount(2);
    m_format.setSampleFormat(QAudioFormat::Float);
    m_avFormat = AV_SAMPLE_FMT_FLT;
    if (!device.isFormatSupported(m_format)) {
        m_format.setSampleFormat(QAudioFormat::Int16);
        m_avFormat = AV_SAMPLE_FMT_S16;
    }
    m_bytesPerFrame = m_format.bytesPerFrame();

    m_sink = new QAudioSink(device, m_format, this);
    m_stream = new PcmStream(this);
    m_stream->open(QIODevice::ReadOnly);
}

AudioEngine::~AudioEngine()
{
    m_sink->stop();
    stopDecoder();
}

bool AudioEngine::load(const QString &path)
{
    m_sink->stop();
    m_playing = false;
    stopDecoder();

    m_loaded = m_decoder.open(path, m_format.sampleRate(), m_format.channelCount(), m_avFormat);
    if (!m_loaded) {
        emit errorOccurred(QStringLiteral("Cannot open %1: %2").arg(path, m_decoder.errorString()));
        m_durationMs = 0;
        return false;
    }
    m_durationMs = m_decoder.durationMs();

    {
        std::lock_guard lock(m_mutex);
        m_buffer.clear();
        m_readOffset = 0;
        m_quit = false;
        m_eof = false;
        m_seekPending = false;
        m_finishedSent = false;
    }
    m_framesPlayed = 0;
    m_thread = std::thread(&AudioEngine::decodeLoop, this);
    return true;
}

void AudioEngine::play()
{
    if (!m_loaded)
        return;
    if (m_sink->state() == QAudio::SuspendedState)
        m_sink->resume();
    else if (m_sink->state() == QAudio::StoppedState || m_sink->state() == QAudio::IdleState)
        m_sink->start(m_stream);
    m_playing = true;
}

void AudioEngine::pause()
{
    if (m_sink->state() == QAudio::ActiveState || m_sink->state() == QAudio::IdleState)
        m_sink->suspend();
    m_playing = false;
}

void AudioEngine::stop()
{
    m_sink->stop();
    m_playing = false;
    stopDecoder();
    m_decoder.close();
    m_loaded = false;
    m_framesPlayed = 0;
    m_durationMs = 0;
}

void AudioEngine::seek(qint64 ms)
{
    if (!m_loaded)
        return;
    ms = std::clamp<qint64>(ms, 0, m_durationMs > 0 ? m_durationMs : ms);
    {
        std::lock_guard lock(m_mutex);
        m_seekPending = true;
        m_seekTarget = ms;
        m_buffer.clear();
        m_readOffset = 0;
        m_eof = false;
        m_finishedSent = false;
    }
    m_framesPlayed = ms * m_format.sampleRate() / 1000;
    m_cv.notify_all();
}

qint64 AudioEngine::positionMs() const
{
    return m_framesPlayed.load() * 1000 / m_format.sampleRate();
}

void AudioEngine::stopDecoder()
{
    if (!m_thread.joinable())
        return;
    {
        std::lock_guard lock(m_mutex);
        m_quit = true;
    }
    m_cv.notify_all();
    m_thread.join();
}

void AudioEngine::decodeLoop()
{
    // Keep roughly one second of audio decoded ahead of the output.
    const qsizetype highWater = qsizetype(m_format.sampleRate()) * m_bytesPerFrame;
    QByteArray chunk;

    std::unique_lock lock(m_mutex);
    while (!m_quit) {
        if (m_seekPending) {
            const qint64 target = m_seekTarget;
            m_seekPending = false;
            lock.unlock();
            m_decoder.seek(target);
            lock.lock();
            continue;
        }
        if (m_eof || bufferedLocked() >= highWater) {
            m_cv.wait(lock);
            continue;
        }

        lock.unlock();
        chunk.clear();
        const bool more = m_decoder.decodeNext(chunk);
        lock.lock();

        if (m_seekPending || m_quit)
            continue; // chunk belongs to the old position
        if (m_readOffset > 0 && m_readOffset > m_buffer.size() / 2) {
            m_buffer.remove(0, m_readOffset);
            m_readOffset = 0;
        }
        m_buffer.append(chunk);
        if (!more)
            m_eof = true;
    }
}

qint64 AudioEngine::readPcm(char *data, qint64 maxSize)
{
    maxSize -= maxSize % m_bytesPerFrame;
    qint64 copied = 0;
    bool reachedEnd = false;
    {
        std::lock_guard lock(m_mutex);
        copied = std::min<qint64>(maxSize, bufferedLocked());
        if (copied > 0) {
            std::memcpy(data, m_buffer.constData() + m_readOffset, size_t(copied));
            m_readOffset += copied;
        }
        if (m_eof && bufferedLocked() == 0 && !m_finishedSent) {
            m_finishedSent = true;
            reachedEnd = true;
        }
    }
    m_cv.notify_one();
    m_framesPlayed += copied / m_bytesPerFrame;

    if (copied < maxSize)
        std::memset(data + copied, 0, size_t(maxSize - copied)); // underrun or end: silence

    if (reachedEnd)
        QMetaObject::invokeMethod(this, &AudioEngine::finished, Qt::QueuedConnection);
    return maxSize;
}
