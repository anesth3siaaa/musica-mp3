import QtQuick

// The three TrackMenu actions as buttons, for people who can't or don't want
// to right-click (e.g. unreliable trackpads).
Row {
    id: root

    property string playLabel: "play"
    property int size: 28
    signal play()
    signal playNext()
    signal addToQueue()

    spacing: 14

    IconButton {
        size: root.size
        source: "assets/icons/play_arrow_filled.svg"
        toolTip: root.playLabel
        onClicked: root.play()
    }
    IconButton {
        size: root.size
        source: "assets/icons/playlist_play.svg"
        toolTip: "play next"
        onClicked: root.playNext()
    }
    IconButton {
        size: root.size
        source: "assets/icons/playlist_add.svg"
        toolTip: "add to queue"
        onClicked: root.addToQueue()
    }
}
