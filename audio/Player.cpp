#include "audio/Player.h"

#include "audio/AudioEngine.h"

#include <QDebug>

Player::Player(QObject *parent) : QObject(parent), m_engine(new AudioEngine(this))
{
    m_positionTimer.setInterval(200);
    connect(&m_positionTimer, &QTimer::timeout, this, &Player::positionChanged);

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

void Player::playTracks(const QVariantList &tracks, int startIndex)
{
    if (tracks.isEmpty())
        return;
    m_queue = tracks;
    playIndex(qBound(0, startIndex, int(tracks.size()) - 1));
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
        playIndex(m_index + 1);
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
        playIndex(m_index - 1);
    }
}

void Player::seekFraction(qreal fraction)
{
    if (!hasTrack() || m_engine->durationMs() <= 0)
        return;
    m_engine->seek(qint64(qBound(0.0, fraction, 1.0) * m_engine->durationMs()));
    emit positionChanged();
}

void Player::playIndex(int index)
{
    // Skip over files that fail to open.
    while (index < m_queue.size()) {
        const QString path = m_queue.at(index).toMap().value(QStringLiteral("path")).toString();
        if (m_engine->load(path)) {
            m_index = index;
            m_engine->play();
            m_positionTimer.start();
            emit currentChanged();
            emit playingChanged();
            emit positionChanged();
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
    emit currentChanged();
    emit playingChanged();
    emit positionChanged();
}
