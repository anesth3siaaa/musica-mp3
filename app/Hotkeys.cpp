#include "app/Hotkeys.h"

#include <QKeySequence>
#include <QSettings>

namespace {
QString key(const QString &id) { return QStringLiteral("hotkeys/") + id; }
} // namespace

const QList<Hotkeys::Action> &Hotkeys::actionList()
{
    static const QList<Action> list = {
        {"playPause", "play / pause", "Space"},
        {"next", "next song", "Ctrl+Right"},
        {"previous", "previous song", "Ctrl+Left"},
        {"forward", "skip forward 5s", "Right"},
        {"back", "skip back 5s", "Left"},
        {"volumeUp", "volume up", "Ctrl+Up"},
        {"volumeDown", "volume down", "Ctrl+Down"},
        {"mute", "mute", "M"},
        {"queue", "show / hide queue", "Q"},
        {"options", "options", "Ctrl+,"},
        {"goBack", "go back", "Esc"},
    };
    return list;
}

Hotkeys::Hotkeys(QObject *parent) : QObject(parent)
{
    QSettings settings;
    for (const Action &a : actionList()) {
        const QString id = QLatin1String(a.id);
        m_bindings.insert(id, settings.value(key(id), QLatin1String(a.defaultSequence)).toString());
    }
}

QVariantList Hotkeys::actions() const
{
    QVariantList list;
    for (const Action &a : actionList())
        list.append(QVariantMap{{QStringLiteral("id"), QLatin1String(a.id)},
                                {QStringLiteral("label"), QLatin1String(a.label)}});
    return list;
}

QVariantMap Hotkeys::defaults() const
{
    QVariantMap map;
    for (const Action &a : actionList())
        map.insert(QLatin1String(a.id), QLatin1String(a.defaultSequence));
    return map;
}

QString Hotkeys::defaultFor(const QString &id) const
{
    for (const Action &a : actionList())
        if (id == QLatin1String(a.id))
            return QLatin1String(a.defaultSequence);
    return {};
}

QString Hotkeys::labelFor(const QString &id) const
{
    for (const Action &a : actionList())
        if (id == QLatin1String(a.id))
            return QLatin1String(a.label);
    return {};
}

void Hotkeys::setRecording(bool on)
{
    if (on == m_recording)
        return;
    m_recording = on;
    emit recordingChanged();
}

QString Hotkeys::sequenceFor(int key, int modifiers) const
{
    switch (key) {
    case Qt::Key_Control: case Qt::Key_Shift: case Qt::Key_Alt: case Qt::Key_Meta:
    case Qt::Key_AltGr: case Qt::Key_CapsLock: case Qt::Key_NumLock: case Qt::Key_unknown:
    case 0:
        return {};
    default:
        break;
    }
    // Keypad is irrelevant for shortcuts; Shift+letter stays "Shift+X".
    const auto mods = Qt::KeyboardModifiers(modifiers) & ~Qt::KeypadModifier;
    return QKeySequence(QKeyCombination(mods, Qt::Key(key))).toString(QKeySequence::PortableText);
}

QString Hotkeys::display(const QString &sequence) const
{
    if (sequence.isEmpty())
        return QStringLiteral("none");
    QString text = QKeySequence::fromString(sequence, QKeySequence::PortableText)
                       .toString(QKeySequence::NativeText);
    // Arrows read better as arrows, and "+" with spaces is easier on the eye.
    const QList<QPair<QString, QString>> pretty = {
        {QStringLiteral("Left"), QStringLiteral("←")},   {QStringLiteral("Right"), QStringLiteral("→")},
        {QStringLiteral("Up"), QStringLiteral("↑")},     {QStringLiteral("Down"), QStringLiteral("↓")},
    };
    QStringList parts = text.split(QLatin1Char('+'));
    // A trailing "+" key splits into an empty last part: keep it as "+".
    if (text.endsWith(QLatin1String("++")) || text == QLatin1String("+")) {
        parts.removeLast();
        parts.last() = QStringLiteral("+");
    }
    for (QString &p : parts)
        for (const auto &[from, to] : pretty)
            if (p == from)
                p = to;
    return parts.join(QStringLiteral(" + "));
}

bool Hotkeys::isDefault(const QString &id) const
{
    return m_bindings.value(id).toString() == defaultFor(id);
}

void Hotkeys::save(const QString &id)
{
    QSettings settings;
    if (isDefault(id))
        settings.remove(key(id));
    else
        settings.setValue(key(id), m_bindings.value(id));
}

QString Hotkeys::assign(const QString &id, const QString &sequence)
{
    if (!m_bindings.contains(id))
        return {};
    QString stolenFrom;
    if (!sequence.isEmpty()) {
        for (auto it = m_bindings.begin(); it != m_bindings.end(); ++it) {
            if (it.key() != id && it.value().toString() == sequence) {
                it.value() = QString();
                save(it.key());
                stolenFrom = labelFor(it.key());
            }
        }
    }
    m_bindings.insert(id, sequence);
    save(id);
    emit bindingsChanged();
    return stolenFrom;
}

void Hotkeys::clear(const QString &id)
{
    assign(id, QString());
}

void Hotkeys::reset(const QString &id)
{
    assign(id, defaultFor(id));
}

void Hotkeys::resetAll()
{
    for (const Action &a : actionList())
        m_bindings.insert(QLatin1String(a.id), QLatin1String(a.defaultSequence));
    QSettings().remove(QStringLiteral("hotkeys"));
    emit bindingsChanged();
}
