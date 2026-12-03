import QtQuick
import QtQuick.Controls.Basic

// Clickable Material icon exported from Figma (icons already carry their color).
Item {
    id: root

    property url source
    property int size: 32
    property bool mirror: false
    property string toolTip: ""
    readonly property alias hovered: mouse.containsMouse

    ToolTip.visible: toolTip.length > 0 && mouse.containsMouse
    ToolTip.delay: 500
    ToolTip.text: toolTip
    signal clicked()

    implicitWidth: size
    implicitHeight: size
    opacity: enabled ? (mouse.pressed ? 0.6 : 1.0) : 0.4

    Image {
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size, root.size)
        fillMode: Image.PreserveAspectFit
        mirror: root.mirror
    }

    Rectangle { // hover highlight
        anchors.centerIn: parent
        width: root.size + 12
        height: width
        radius: width / 2
        color: "white"
        opacity: mouse.containsMouse ? 0.08 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
