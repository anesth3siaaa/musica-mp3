import QtQuick
import Musica.Core

// Bottom player bar (Figma: Rectangle 2 at y=909, 115px tall).
Rectangle {
    id: root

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

    // Now playing + progress, centered.
    Text {
        id: nowPlaying
        width: 481
        anchors.horizontalCenter: parent.horizontalCenter
        y: 16
        height: 46
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Player.hasTrack ? Player.title + " - " + Player.artist : ""
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontNowPlaying
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        fontSizeMode: Text.VerticalFit
        minimumPixelSize: 16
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
            source: "assets/icons/menu.svg"
            onClicked: root.menuClicked()
        }
        IconButton {
            source: "assets/icons/settings.svg"
            onClicked: root.settingsClicked()
        }
    }
}
