import QtQuick
import Musica.Core

// Bottom player bar (Figma: Rectangle 2 at y=909, 115px tall).
Rectangle {
    id: root

    property bool queueOpen: false
    signal settingsClicked()
    signal menuClicked()

    implicitHeight: Theme.playerBarHeight
    color: Theme.surface
    radius: Theme.barRadius

    // Transport: prev / play-pause / next, 32px icons, 34px apart, starting 55px from the left.
    Row {
        x: 55
        anchors.verticalCenter: parent.verticalCenter
        spacing: 34

        IconButton {
            source: "assets/icons/skip_previous_filled.svg"
            enabled: Player.hasTrack
            onClicked: Player.previous()
        }
        IconButton {
            source: Player.playing ? "assets/icons/pause.svg" : "assets/icons/play_arrow_filled.svg"
            enabled: Player.hasTrack
            onClicked: Player.toggle()
        }
        IconButton {
            source: "assets/icons/skip_next_filled.svg"
            enabled: Player.hasTrack
            onClicked: Player.next()
        }
    }

    // Now playing: song title, then "album · artist" underneath; progress below.
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        width: 481
        spacing: 0

        Text {
            width: parent.width
            height: 32
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Player.title
            color: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontNowPlaying
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            height: 24
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            visible: Player.hasTrack
            text: [Player.album, Player.artist].filter(s => s.length > 0).join(" · ")
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
            elide: Text.ElideRight
        }
    }

    Item {
        id: progress
        width: 472
        height: 10
        anchors.horizontalCenter: parent.horizontalCenter
        y: 79

        readonly property real fraction: Player.duration > 0
                                         ? Math.min(1, Player.position / Player.duration) : 0

        Rectangle {
            anchors.fill: parent
            radius: 5
            color: Theme.track
        }
        Rectangle {
            width: Math.max(height, parent.width * progress.fraction)
            height: parent.height
            radius: 5
            color: Theme.accent
            visible: Player.hasTrack
        }
        MouseArea {
            anchors.fill: parent
            anchors.margins: -8 // easier to hit
            enabled: Player.hasTrack
            cursorShape: Qt.PointingHandCursor
            onClicked: (mouse) => Player.seekFraction((mouse.x - 8) / progress.width)
        }
    }

    // Right side: menu, settings.
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 64
        anchors.verticalCenter: parent.verticalCenter
        spacing: 48

        IconButton {
            source: root.queueOpen ? "assets/icons/menu_open.svg" : "assets/icons/menu.svg"
            toolTip: root.queueOpen ? "hide queue" : "show queue"
            onClicked: root.menuClicked()
        }
        IconButton {
            source: "assets/icons/settings.svg"
            onClicked: root.settingsClicked()
        }
    }
}
