import QtQuick
import QtQuick.Controls.Basic
import Musica.Core

// Asks for a name, in the style of the Figma notification popups (Frame 12):
// accent title bar, #373737 body with a 2px #2b2b2b border, #595959 pill
// buttons. The name is checked as you type (`validate` returns "" or a
// reason); Enter confirms, Esc cancels.
Popup {
    id: root

    property string title: "new playlist"
    property string confirmLabel: "create"
    property var validate: (name) => ""
    signal accepted(string name)

    readonly property string problem: validate(field.text)
    readonly property bool canConfirm: field.text.trim() !== "" && problem === ""

    function ask(initialText) {
        field.text = initialText || ""
        root.open()
        field.forceActiveFocus()
        field.selectAll()
    }
    function confirm() {
        if (!root.canConfirm)
            return
        root.accepted(field.text.trim())
        root.close()
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: 420
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    onOpened: field.forceActiveFocus()

    Overlay.modal: Rectangle { color: "#80000000" }

    background: Rectangle {
        radius: 19
        color: Theme.background
        border.color: "#2b2b2b"
        border.width: 2
    }

    contentItem: Column {
        spacing: 0

        Rectangle { // title bar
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

        Item { width: 1; height: 20 }

        TextField {
            id: field
            x: 20
            width: parent.width - 40
            height: 41
            leftPadding: 20
            rightPadding: 20
            placeholderText: "name"
            placeholderTextColor: "#6b6b6b"
            color: "black"
            selectionColor: Theme.accent
            selectedTextColor: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontField
            background: Rectangle {
                radius: height / 2
                color: Theme.field
                border.width: root.problem && field.text.trim() ? 2 : 0
                border.color: "#c93b3b"
            }
            Keys.onReturnPressed: root.confirm()
            Keys.onEnterPressed: root.confirm()
        }

        Text { // why the name can't be used
            x: 30
            width: parent.width - 60
            height: 30
            verticalAlignment: Text.AlignVCenter
            text: field.text.trim() ? root.problem : ""
            color: "#ff7a7a"
            font.family: Theme.fontFamily
            font.pixelSize: 14
            elide: Text.ElideRight
        }

        Row {
            x: 2
            width: parent.width - 4
            spacing: 2

            component PillButton: Rectangle {
                id: pill
                property string label
                property bool primary: false
                signal clicked()
                width: (parent.width - 2) / 2
                height: 34
                radius: 17
                color: primary ? (enabled ? Theme.accent : "#6e4d85")
                               : (pillMouse.containsMouse ? "#666666" : "#595959")
                Text {
                    anchors.centerIn: parent
                    text: pill.label
                    color: pill.enabled ? Theme.textPrimary : "#bdbdbd"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }
                MouseArea {
                    id: pillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: pill.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: pill.clicked()
                }
            }

            PillButton {
                label: "cancel"
                onClicked: root.close()
            }
            PillButton {
                label: root.confirmLabel
                primary: true
                enabled: root.canConfirm
                onClicked: root.confirm()
            }
        }

        Item { width: 1; height: 2 }
    }
}
