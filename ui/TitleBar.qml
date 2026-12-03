import QtQuick

// Custom window title bar (Figma: Frame 1). Draggable; double-click toggles maximize.
Rectangle {
    id: root

    required property Window window
    property alias currentTab: tabs.currentIndex
    property bool showTabs: true

    implicitHeight: Theme.titleBarHeight
    color: Theme.surface
    topLeftRadius: root.window.visibility === Window.Maximized ? 0 : Theme.barRadius
    topRightRadius: topLeftRadius

    function toggleMaximized() {
        if (root.window.visibility === Window.Maximized)
            root.window.showNormal()
        else
            root.window.showMaximized()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onPressed: root.window.startSystemMove()
        onDoubleClicked: root.toggleMaximized()
    }

    Text {
        // Logo box is 163px wide at the left edge, text centered in it.
        x: 0
        width: 163
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: "MUSICA"
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontLogo
    }

    TabSwitch {
        id: tabs
        anchors.centerIn: parent
        visible: root.showTabs
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 30
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 0.5

        IconButton {
            size: 24
            source: "assets/icons/keyboard_arrow_down.svg"
            onClicked: root.window.showMinimized()
        }
        IconButton {
            size: 24
            source: "assets/icons/keyboard_arrow_up.svg"
            onClicked: root.toggleMaximized()
        }
        IconButton {
            size: 24
            source: "assets/icons/close.svg"
            onClicked: root.window.close()
        }
    }
}
