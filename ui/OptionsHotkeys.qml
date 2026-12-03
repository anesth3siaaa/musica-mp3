import QtQuick
import Musica.Core

// Options > hotkeys. Figma has no design for this tab yet ("im too lazy to do
// this rn"), so it reuses the options language: 36px labels on the left and a
// #d9d9d9 pill (the dropdown) for each shortcut. Click a pill, press the new
// keys; Esc cancels. Keys already used elsewhere move to the new action.
Item {
    id: root

    property string recordingId: ""
    property string message: ""
    readonly property string hint: "click a shortcut, then press the new keys. esc cancels."

    onRecordingIdChanged: Hotkeys.recording = recordingId !== ""
    onVisibleChanged: if (!visible) recordingId = ""
    Component.onDestruction: Hotkeys.recording = false

    Timer { id: messageTimer; interval: 4000; onTriggered: root.message = "" }
    function say(text) { message = text; messageTimer.restart() }

    component Link: Text {
        id: link
        signal clicked()
        anchors.verticalCenter: parent.verticalCenter
        color: linkMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontBody
        MouseArea {
            id: linkMouse
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: link.clicked()
        }
    }

    Text {
        x: 36
        y: 36
        text: root.message || root.hint
        color: root.message ? Theme.accent : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontBody
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.topMargin: 72
        contentHeight: column.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column
            width: flick.width
            spacing: 25
            bottomPadding: 32

            Repeater {
                model: Hotkeys.actions
                delegate: OptionRow {
                    id: row
                    required property var modelData
                    readonly property string actionId: modelData.id
                    readonly property string sequence: Hotkeys.bindings[actionId] || ""
                    readonly property bool recording: root.recordingId === actionId
                    label: modelData.label

                    Rectangle { // the shortcut pill
                        id: pill
                        width: 337
                        height: 41
                        radius: height / 2
                        color: row.recording ? Theme.accent : Theme.field
                        opacity: pillMouse.containsMouse && !row.recording ? 0.9 : 1.0
                        focus: row.recording

                        Text {
                            anchors.fill: parent
                            leftPadding: 20
                            rightPadding: 20
                            verticalAlignment: Text.AlignVCenter
                            text: row.recording ? "press keys…" : Hotkeys.display(row.sequence)
                            color: row.recording ? Theme.textPrimary
                                   : row.sequence ? "black" : "#6b6b6b"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontField
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: pillMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.recordingId = row.recording ? "" : row.actionId
                                if (root.recordingId)
                                    pill.forceActiveFocus()
                            }
                        }

                        // While recording, every key comes here instead of
                        // triggering a shortcut.
                        Keys.onShortcutOverride: (event) => event.accepted = row.recording
                        Keys.onPressed: (event) => {
                            if (!row.recording)
                                return
                            event.accepted = true
                            if (event.key === Qt.Key_Escape && event.modifiers === Qt.NoModifier) {
                                root.recordingId = ""
                                return
                            }
                            const seq = Hotkeys.sequenceFor(event.key, event.modifiers)
                            if (!seq)
                                return // a lone modifier: wait for the rest
                            const from = Hotkeys.assign(row.actionId, seq)
                            root.recordingId = ""
                            if (from)
                                root.say(Hotkeys.display(seq) + " was removed from “" + from + "”.")
                        }
                        onActiveFocusChanged: if (!activeFocus && row.recording) root.recordingId = ""
                    }

                    Row {
                        x: pill.width + 24
                        height: parent.height
                        spacing: 20
                        Link {
                            visible: row.sequence !== Hotkeys.defaults[row.actionId] && !row.recording
                            text: "reset"
                            onClicked: Hotkeys.reset(row.actionId)
                        }
                        Link {
                            visible: row.sequence !== "" && !row.recording
                            text: "remove"
                            onClicked: Hotkeys.clear(row.actionId)
                        }
                    }
                }
            }

            Item { width: 1; height: 8 }

            Rectangle { // "reset all" (Figma popup button style: #595959, 34px, radius 17)
                x: 551
                width: 337
                height: 34
                radius: 17
                color: resetMouse.containsMouse ? "#666666" : "#595959"
                Text {
                    anchors.centerIn: parent
                    text: "reset all"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }
                MouseArea {
                    id: resetMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Hotkeys.resetAll()
                        root.say("all shortcuts are back to their defaults.")
                    }
                }
            }
        }
    }
}
