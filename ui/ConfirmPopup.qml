import QtQuick
import QtQuick.Controls.Basic

// A question with up to three answers, in the Figma notification style
// (Frame 12): accent title bar, 12–16px message, #595959 pill buttons with
// the last one highlighted. `chosen(index)` reports the button.
Popup {
    id: root

    property string title
    property string message
    property var buttons: ["cancel", "ok"]
    signal chosen(int index)

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 460
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: "#80000000" }

    background: Rectangle {
        radius: 19
        color: Theme.background
        border.color: "#2b2b2b"
        border.width: 2
    }

    contentItem: Column {
        Rectangle {
            width: parent.width
            height: 39
            color: Theme.accent
            topLeftRadius: 19
            topRightRadius: 19
            Text {
                anchors.centerIn: parent
                text: root.title
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontField
            }
        }
        Text {
            x: 24
            width: parent.width - 48
            topPadding: 20
            bottomPadding: 20
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: root.message
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
        }
        Row {
            id: buttonRow
            x: 2
            width: parent.width - 4
            spacing: 2
            Repeater {
                model: root.buttons
                delegate: Rectangle {
                    id: pill
                    required property string modelData
                    required property int index
                    readonly property bool primary: index === root.buttons.length - 1
                    width: (buttonRow.width - 2 * (root.buttons.length - 1)) / root.buttons.length
                    height: 34
                    radius: 17
                    color: primary ? (mouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
                                   : (mouse.containsMouse ? "#666666" : "#595959")
                    Text {
                        anchors.centerIn: parent
                        text: pill.modelData
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontField
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.close(); root.chosen(pill.index) }
                    }
                }
            }
        }
        Item { width: 1; height: 2 }
    }
}
