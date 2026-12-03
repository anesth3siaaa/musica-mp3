import QtQuick

// The TrackMenu actions as buttons (play, play next, add to queue, add to
// playlist), for people who can't or don't want to right-click (e.g.
// unreliable trackpads). "show metadata" stays right-click only.
Row {
    id: root

    property string playLabel: "play"
    property int size: 28
    readonly property bool anyHovered: playButton.hovered || nextButton.hovered
                                       || queueButton.hovered || playlistButton.hovered
    signal play()
    signal playNext()
    signal addToQueue()
    signal addToPlaylist()

    spacing: 14

    IconButton {
        id: playButton
        size: root.size
        source: "assets/icons/play_arrow_filled.svg"
        toolTip: root.playLabel
        onClicked: root.play()
    }
    IconButton {
        id: nextButton
        size: root.size
        source: "assets/icons/playlist_play.svg"
        toolTip: "play next"
        onClicked: root.playNext()
    }
    IconButton {
        id: queueButton
        size: root.size
        source: "assets/icons/playlist_add.svg"
        toolTip: "add to queue"
        onClicked: root.addToQueue()
    }
    IconButton {
        id: playlistButton
        size: root.size
        source: "assets/icons/library_add.svg"
        toolTip: "add to playlist"
        onClicked: root.addToPlaylist()
    }
}
