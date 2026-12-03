#pragma once

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

/// Keyboard shortcuts (options › hotkeys). Each action has a default key
/// sequence that the user can change; changes are saved in QSettings
/// ("hotkeys/<id>"). Sequences are stored as QKeySequence portable text.
/// These are in-app shortcuts (the window has focus); system-wide media keys
/// are a separate, platform-specific step.
class Hotkeys : public QObject
{
    Q_OBJECT
    /// [{ id, label }] in display order.
    Q_PROPERTY(QVariantList actions READ actions CONSTANT)
    /// id -> portable sequence ("" = no shortcut). Bind Shortcut.sequence to it.
    Q_PROPERTY(QVariantMap bindings READ bindings NOTIFY bindingsChanged)
    /// id -> default portable sequence.
    Q_PROPERTY(QVariantMap defaults READ defaults CONSTANT)
    /// True while the options tab is waiting for a key press, so shortcuts
    /// don't fire meanwhile.
    Q_PROPERTY(bool recording READ recording WRITE setRecording NOTIFY recordingChanged)

public:
    explicit Hotkeys(QObject *parent = nullptr);

    QVariantList actions() const;
    QVariantMap bindings() const { return m_bindings; }
    QVariantMap defaults() const;
    bool recording() const { return m_recording; }
    void setRecording(bool on);

    /// Portable text for a key event, or "" for a lone modifier key.
    Q_INVOKABLE QString sequenceFor(int key, int modifiers) const;
    /// Human-readable form, e.g. "Ctrl + →".
    Q_INVOKABLE QString display(const QString &sequence) const;
    Q_INVOKABLE bool isDefault(const QString &id) const;

    /// Assigns `sequence` to `id`. If another action had it, that action loses
    /// it; returns that action's label ("" if none).
    Q_INVOKABLE QString assign(const QString &id, const QString &sequence);
    Q_INVOKABLE void clear(const QString &id);
    Q_INVOKABLE void reset(const QString &id);
    Q_INVOKABLE void resetAll();

signals:
    void bindingsChanged();
    void recordingChanged();

private:
    struct Action
    {
        const char *id;
        const char *label;
        const char *defaultSequence;
    };
    static const QList<Action> &actionList();
    QString defaultFor(const QString &id) const;
    QString labelFor(const QString &id) const;
    void save(const QString &id);

    QVariantMap m_bindings;
    bool m_recording = false;
};
