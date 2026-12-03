import QtQuick
import QtQuick.Controls.Basic
import Musica.Core

// Right-click menu for songs, albums and playlists. TrackButtons offers the
// play / queue / playlist actions as visible buttons too, so they're reachable
// without right-click.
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

    // The "add to playlist" submenu's entry.
    delegate: MenuEntry { iconSource: subMenu ? "assets/icons/library_add.svg" : "" }

    MenuEntry {
        text: root.playLabel
        iconSource: "assets/icons/play_arrow_filled.svg"
        onTriggered: Player.playTracks(root.playTracks, root.playIndex)
    }
    MenuEntry {
        text: "play next"
        iconSource: "assets/icons/playlist_play.svg"
        onTriggered: Player.playNext(root.queueTracks)
    }
    MenuEntry {
        text: "add to queue"
        iconSource: "assets/icons/playlist_add.svg"
        onTriggered: Player.addToQueue(root.queueTracks)
    }
    PlaylistMenu {
        tracks: root.queueTracks
    }
    MenuSeparator {
        visible: root.singleSong
        height: visible ? implicitHeight : 0
        contentItem: Rectangle { implicitHeight: 1; color: "#5a5a5a" }
    }
    MenuEntry {
        visible: root.singleSong
        text: "show metadata"
        iconSource: "assets/icons/info.svg"
        onTriggered: metadata.show(root.queueTracks[0])
    }

    MetadataPopup { id: metadata }
}
