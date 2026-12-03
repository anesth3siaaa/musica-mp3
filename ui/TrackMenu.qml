import QtQuick
import QtQuick.Controls.Basic
import Musica.Core

// Right-click menu for songs and albums. TrackButtons offers the first three
// actions as visible buttons, so they're reachable without right-click.
// "show metadata" is right-click only, and only for a single song.
Menu {
    id: root

    // What "play" plays (replacing the queue), and from which index.
    property var playTracks: []
    property int playIndex: 0
    // What "play next" / "add to queue" add.
    property var queueTracks: []
    property string playLabel: "play"

    readonly property bool singleSong: queueTracks.length === 1

    // Opens at the mouse with the given tracks.
    function openFor(playTracks, playIndex, queueTracks, playLabel) {
        root.playTracks = playTracks
        root.playIndex = playIndex
        root.queueTracks = queueTracks
        root.playLabel = playLabel
        root.popup()
    }

    topPadding: 8
    bottomPadding: 8

    background: Rectangle {
        implicitWidth: 220
        radius: Theme.tabRadius
        color: Theme.surfaceHigh
        border.color: "#505050"
    }

    component Entry: MenuItem {
        id: item
        property url iconSource
        // Hidden entries take no space.
        height: visible ? implicitHeight : 0
        implicitHeight: 44
        leftPadding: 16
        contentItem: Row {
            spacing: 12
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24
                source: item.iconSource
                sourceSize: Qt.size(24, 24)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: item.text
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBody
            }
        }
        background: Rectangle {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            radius: 12
            color: item.highlighted ? Theme.accent : "transparent"
        }
    }

    Entry {
        text: root.playLabel
        iconSource: "assets/icons/play_arrow_filled.svg"
        onTriggered: Player.playTracks(root.playTracks, root.playIndex)
    }
    Entry {
        text: "play next"
        iconSource: "assets/icons/playlist_play.svg"
        onTriggered: Player.playNext(root.queueTracks)
    }
    Entry {
        text: "add to queue"
        iconSource: "assets/icons/playlist_add.svg"
        onTriggered: Player.addToQueue(root.queueTracks)
    }
    MenuSeparator {
        visible: root.singleSong
        height: visible ? implicitHeight : 0
        contentItem: Rectangle { implicitHeight: 1; color: "#5a5a5a" }
    }
    Entry {
        visible: root.singleSong
        text: "show metadata"
        iconSource: "assets/icons/info.svg"
        onTriggered: metadata.show(root.queueTracks[0])
    }

    MetadataPopup { id: metadata }
}
