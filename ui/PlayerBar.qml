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

    // Right side: volume, menu, settings.
    Row {
        id: rightControls
        anchors.right: parent.right
        anchors.rightMargin: 64
        anchors.verticalCenter: parent.verticalCenter
        spacing: 48

        // Volume: speaker icon (click to mute) + slider up to the "volume slider
        // maximum" option. On narrow windows only the icon shows; the mouse
        // wheel over it changes the volume too.
        Row {
            id: volume
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            property real unmuted: Player.volume > 0 ? Player.volume : Player.volumeMax / 2
            // Room between the now-playing column and the menu/settings buttons.
            readonly property real room: (root.width - 481) / 2 - 64 - 32 * 2 - 48 * 2 - 32 - 12 - 24
            readonly property real sliderWidth: Math.min(120, room)

            IconButton {
                id: speaker
                anchors.verticalCenter: parent.verticalCenter
                source: Player.volume <= 0 ? "assets/icons/volume_off.svg"
                        : Player.volume < Player.volumeMax / 3 ? "assets/icons/volume_mute.svg"
                        : Player.volume < Player.volumeMax * 2 / 3 ? "assets/icons/volume_down.svg"
                        : "assets/icons/volume_up.svg"
                toolTip: Player.volume <= 0 ? "unmute"
                         : "volume " + Math.round(Player.volume / Player.volumeMax * 100) + "%"
                onClicked: {
                    if (Player.volume > 0) {
                        volume.unmuted = Player.volume
                        Player.volume = 0
                    } else {
                        Player.volume = volume.unmuted
                    }
                }
            }

            Item {
                id: volumeTrack
                visible: volume.sliderWidth >= 60
                width: visible ? volume.sliderWidth : 0
                height: 10
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: Theme.track
                }
                Rectangle {
                    width: Math.max(height, parent.width * Player.volume / Player.volumeMax)
                    height: parent.height
                    radius: 5
                    color: Theme.accent
                    visible: Player.volume > 0
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -8 // easier to hit
                    cursorShape: Qt.PointingHandCursor
                    function set(mouseX) {
                        const f = Math.max(0, Math.min(1, (mouseX - 8) / volumeTrack.width))
                        Player.volume = f * Player.volumeMax
                    }
                    onPressed: (mouse) => set(mouse.x)
                    onPositionChanged: (mouse) => { if (pressed) set(mouse.x) }
                }
            }

            WheelHandler {
                target: null
                onWheel: (event) => {
                    const step = Player.volumeMax / 20 * (event.angleDelta.y > 0 ? 1 : -1)
                    Player.volume = Math.max(0, Math.min(Player.volumeMax, Player.volume + step))
                }
            }
        }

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
