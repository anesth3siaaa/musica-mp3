#include "audio/Player.h"

#include "audio/AudioEngine.h"

#include <QAudioDevice>
#include <QDebug>
#include <QMediaDevices>
#include <QSettings>
#include <QtMultimedia/qaudio.h> // QAudio (Qt 6.5+; an alias of QtAudio from 6.7)

namespace {
QString key(const char *name) { return QStringLiteral("audio/") + QLatin1String(name); }
}

Player::Player(QObject *parent) : QObject(parent), m_engine(new AudioEngine(this))
{
    m_positionTimer.setInterval(200);
    connect(&m_positionTimer, &QTimer::timeout, this, &Player::positionChanged);

    QSettings settings;
    if (settings.contains(key("volumeMax"))) {
        // Earlier versions saved a slider maximum and an absolute volume under it.
        const qreal max = qBound(0.1, settings.value(key("volumeMax")).toReal(), 1.0);
        settings.setValue(key("globalVolume"), max);
        settings.setValue(key("volume"), settings.value(key("volume"), max).toReal() / max);
        settings.remove(key("volumeMax"));
    }
    m_globalVolume = qBound(0.1, settings.value(key("globalVolume"), 1.0).toReal(), 1.0);
    m_volume = qBound(0.0, settings.value(key("volume"), 1.0).toReal(), 1.0);
    m_crossfade = settings.value(key("crossfade"), false).toBool();
    m_crossfadeSeconds = qBound(0.0, settings.value(key("crossfadeSeconds"), 2.0).toReal(), 5.0);
    m_outputDevice = settings.value(key("outputDevice")).toString();
    applyVolume();
    applyCrossfade();
    m_engine->setPreferredDevice(m_outputDevice.toUtf8());

    auto *devices = new QMediaDevices(this);
    connect(devices, &QMediaDevices::audioOutputsChanged, this, &Player::outputDevicesChanged);

    // The preloaded next song took over (gapless or crossfade).
    connect(m_engine, &AudioEngine::advanced, this, [this] {
        ++m_index;
        emit currentChanged();
        emit positionChanged();
        updateNext();
    });
    connect(this, &Player::queueChanged, this, &Player::updateNext);

    connect(m_engine, &AudioEngine::finished, this, [this] {
        if (m_index + 1 < m_queue.size())
            playIndex(m_index + 1);
        else
            stopAll();
    });
    connect(m_engine, &AudioEngine::errorOccurred, this,
            [](const QString &msg) { qWarning().noquote() << msg; });
}

bool Player::isPlaying() const
{
    return m_engine->isPlaying();
}

QString Player::title() const
{
    return hasTrack() ? m_queue.at(m_index).toMap().value(QStringLiteral("title")).toString() : QString();
}

QString Player::artist() const
{
    return hasTrack() ? m_queue.at(m_index).toMap().value(QStringLiteral("artist")).toString() : QString();
}

QString Player::album() const
{
    return hasTrack() ? m_queue.at(m_index).toMap().value(QStringLiteral("album")).toString() : QString();
}

QString Player::currentPath() const
{
    return hasTrack() ? m_queue.at(m_index).toMap().value(QStringLiteral("path")).toString() : QString();
}

qint64 Player::position() const
{
    return m_engine->positionMs();
}

qint64 Player::duration() const
{
    return m_engine->durationMs();
}

void Player::setVolume(qreal v)
{
    v = qBound(0.0, v, 1.0);
    if (qFuzzyCompare(v + 1, m_volume + 1))
        return;
    m_volume = v;
    QSettings().setValue(key("volume"), v);
    applyVolume();
    emit volumeChanged();
}

void Player::setGlobalVolume(qreal v)
{
    v = qBound(0.1, v, 1.0);
    if (qFuzzyCompare(v, m_globalVolume))
        return;
    m_globalVolume = v;
    QSettings().setValue(key("globalVolume"), v);
    applyVolume();
    emit volumeChanged();
}

void Player::applyVolume()
{
    // Sliders feel even on a logarithmic (perceptual) scale.
    m_engine->setVolume(QAudio::convertVolume(m_globalVolume * m_volume, QAudio::LogarithmicVolumeScale,
                                              QAudio::LinearVolumeScale));
}

void Player::setCrossfade(bool on)
{
    if (on == m_crossfade)
        return;
    m_crossfade = on;
    QSettings().setValue(key("crossfade"), on);
    applyCrossfade();
    emit crossfadeChanged();
}

void Player::setCrossfadeSeconds(qreal sec)
{
    sec = qBound(0.0, sec, 5.0);
    if (qFuzzyCompare(sec + 1, m_crossfadeSeconds + 1))
        return;
    m_crossfadeSeconds = sec;
    QSettings().setValue(key("crossfadeSeconds"), sec);
    applyCrossfade();
    emit crossfadeChanged();
}

void Player::applyCrossfade()
{
    // Off still means gapless: the next song is preloaded either way.
    m_engine->setCrossfadeMs(m_crossfade ? int(m_crossfadeSeconds * 1000) : 0);
}

QVariantList Player::outputDevices() const
{
    QVariantList list{QVariantMap{{QStringLiteral("id"), QString()},
                                  {QStringLiteral("name"), QStringLiteral("system default")}}};
    const QList<QAudioDevice> outputs = QMediaDevices::audioOutputs();
    for (const QAudioDevice &d : outputs)
        list.append(QVariantMap{{QStringLiteral("id"), QString::fromUtf8(d.id())},
                                {QStringLiteral("name"), d.description()}});
    return list;
}

void Player::setOutputDevice(const QString &id)
{
    if (id == m_outputDevice)
        return;
    m_outputDevice = id;
    QSettings().setValue(key("outputDevice"), id);
    m_engine->setPreferredDevice(id.toUtf8());
    emit outputDevicesChanged();
}

void Player::updateNext()
{
    const bool hasNext = hasTrack() && m_index + 1 < m_queue.size();
    m_engine->setNext(hasNext ? m_queue.at(m_index + 1).toMap().value(QStringLiteral("path")).toString()
                              : QString());
}

void Player::playTracks(const QVariantList &tracks, int startIndex)
{
    if (tracks.isEmpty())
        return;
    m_queue = tracks;
    emit queueChanged();
    playIndex(qBound(0, startIndex, int(tracks.size()) - 1));
}

void Player::playNext(const QVariantList &tracks)
{
    if (tracks.isEmpty())
        return;
    if (!hasTrack()) {
        startQueuePaused(tracks);
        return;
    }
    for (qsizetype i = 0; i < tracks.size(); ++i)
        m_queue.insert(m_index + 1 + i, tracks.at(i));
    emit queueChanged();
    emit queued(int(tracks.size()), true);
}

void Player::addToQueue(const QVariantList &tracks)
{
    if (tracks.isEmpty())
        return;
    if (!hasTrack()) {
        startQueuePaused(tracks);
        return;
    }
    m_queue.append(tracks);
    emit queueChanged();
    emit queued(int(tracks.size()), false);
}

void Player::startQueuePaused(const QVariantList &tracks)
{
    // Nothing loaded: queue the tracks and load the first one, but don't start
    // playback by surprise. The play button starts it.
    m_queue = tracks;
    emit queueChanged();
    playIndex(0, false);
    emit queued(int(tracks.size()), false);
}

void Player::jumpTo(int index)
{
    if (index >= 0 && index < m_queue.size())
        playIndex(index);
}

void Player::removeAt(int index)
{
    if (index < 0 || index >= m_queue.size())
        return;
    m_queue.removeAt(index);
    if (index < m_index) {
        --m_index;
        emit queueChanged();
        emit currentChanged();
    } else if (index == m_index) {
        // Removing the current song moves on to the one that took its place.
        const bool wasPlaying = m_engine->isPlaying();
        emit queueChanged();
        if (index < m_queue.size())
            playIndex(index, wasPlaying);
        else
            stopAll();
    } else {
        emit queueChanged();
    }
}

void Player::clearUpcoming()
{
    if (!hasTrack() || m_index + 1 >= m_queue.size())
        return;
    m_queue.erase(m_queue.begin() + m_index + 1, m_queue.end());
    emit queueChanged();
}

void Player::toggle()
{
    if (!hasTrack())
        return;
    if (m_engine->isPlaying()) {
        m_engine->pause();
        m_positionTimer.stop();
    } else {
        m_engine->play();
        m_positionTimer.start();
    }
    emit playingChanged();
}

void Player::next()
{
    if (m_index + 1 < m_queue.size())
        playIndex(m_index + 1, m_engine->isPlaying());
}

void Player::previous()
{
    if (!hasTrack())
        return;
    // Like most players: restart the track unless we're at its very beginning.
    if (m_engine->positionMs() > 3000 || m_index == 0) {
        m_engine->seek(0);
        emit positionChanged();
    } else {
        playIndex(m_index - 1, m_engine->isPlaying());
    }
}

void Player::seekFraction(qreal fraction)
{
    if (!hasTrack() || m_engine->durationMs() <= 0)
        return;
    m_engine->seek(qint64(qBound(0.0, fraction, 1.0) * m_engine->durationMs()));
    emit positionChanged();
}

void Player::seekBy(qint64 ms)
{
    if (!hasTrack())
        return;
    const qint64 target = m_engine->positionMs() + ms;
    if (m_engine->durationMs() > 0 && target >= m_engine->durationMs()) {
        next(); // skipping past the end moves on, like reaching it would
        return;
    }
    m_engine->seek(qMax<qint64>(0, target));
    emit positionChanged();
}

void Player::toggleMute()
{
    if (m_volume > 0) {
        m_unmutedVolume = m_volume;
        setVolume(0);
    } else {
        setVolume(m_unmutedVolume > 0 ? m_unmutedVolume : 0.5);
    }
}

void Player::playIndex(int index, bool autoplay)
{
    // Skip over files that fail to open.
    while (index < m_queue.size()) {
        const QString path = m_queue.at(index).toMap().value(QStringLiteral("path")).toString();
        if (m_engine->load(path)) {
            m_index = index;
            if (autoplay) {
                m_engine->play();
                m_positionTimer.start();
            } else {
                m_positionTimer.stop();
            }
            emit currentChanged();
            emit playingChanged();
            emit positionChanged();
            updateNext();
            return;
        }
        ++index;
    }
    stopAll();
}

void Player::stopAll()
{
    m_engine->stop();
    m_positionTimer.stop();
    m_index = -1;
    m_queue.clear();
    emit queueChanged();
    emit currentChanged();
    emit playingChanged();
    emit positionChanged();
}
