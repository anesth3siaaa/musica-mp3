import QtQuick
import Musica.Core

// Playlist page, in the album page's style: picture (or mosaic), name, song
// count and length, play / play next / add to queue, and the song list.
// Songs that can't be found are shown dimmed as "missing" and are skipped
// when playing. Like the album page, a single click only selects a song.
Item {
    id: root

    property string playlistPath
    property real rightInset: 0
    property var playlist: ({})
    signal back()

    readonly property var tracks: playlist.tracks || []
    // What actually plays: the songs that exist.
    readonly property var playable: tracks.filter(t => !t.missing)

    function reload() {
        const y = list.contentY
        root.playlist = root.playlistPath ? Playlists.details(root.playlistPath) : ({})
        if (root.playlistPath && !root.playlist.path) {
            root.back() // the file was deleted or moved away
            return
        }
        list.contentY = y // an edit made elsewhere shouldn't jump the list to the top
    }
    onPlaylistPathChanged: reload()
    Connections {
        target: Playlists
        function onListChanged() { if (root.visible || root.playlistPath) root.reload() }
        function onRenamed(oldPath, newPath) { if (oldPath === root.playlistPath) root.playlistPath = newPath }
    }

    // Index of a row within `playable` (rows before it that are missing don't count).
    function playableIndex(row) {
        let n = 0
        for (let i = 0; i < row; ++i)
            if (!root.tracks[i].missing)
                ++n
        return n
    }

    function formatTime(ms) {
        const s = Math.round(ms / 1000)
        const m = Math.floor(s / 60)
        return m + ":" + String(s % 60).padStart(2, "0")
    }
    function formatTotal(ms) {
        if (ms < 60000)
            return Math.round(ms / 1000) + " sec"
        const min = Math.round(ms / 60000)
        return min >= 60 ? Math.floor(min / 60) + " h " + (min % 60) + " min" : min + " min"
    }

    IconButton {
        x: 36
        y: 14
        size: 75
        source: "assets/icons/chevron_backward.svg"
        onClicked: root.back()
    }

    // ---- Header ----
    PlaylistCover {
        id: cover
        x: 135
        y: 30
        width: 220
        height: 220
        picture: root.playlist.cover || ""
        mosaic: root.playlist.mosaic || []
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: 40
        anchors.right: parent.right
        anchors.rightMargin: 48
        anchors.verticalCenter: cover.verticalCenter
        spacing: 6

        Text {
            text: "playlist"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
        }
        Text {
            width: parent.width
            height: 72
            verticalAlignment: Text.AlignVCenter
            text: root.playlist.name || ""
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontHeading
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 36
            elide: Text.ElideRight
        }
        Text {
            text: {
                const n = root.tracks.length
                let s = n + (n === 1 ? " song" : " songs")
                if (root.playable.length > 0)
                    s += " · " + root.formatTotal(root.playlist.totalMs || 0)
                if (root.playlist.missing > 0)
                    s += " · " + root.playlist.missing + " missing"
                return s
            }
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
        }
        Item { width: 1; height: 8 }
        Row {
            spacing: 20
            opacity: root.playable.length > 0 ? 1.0 : 0.4
            enabled: root.playable.length > 0

            Rectangle { // play pill
                width: 160
                height: 52
                radius: Theme.tabRadius
                color: playMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 28; height: 28
                        source: "assets/icons/play_arrow_filled.svg"
                        sourceSize: Qt.size(28, 28)
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "play"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontField
                    }
                }
                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Player.playTracks(root.playable, 0)
                }
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/icons/playlist_play.svg"
                toolTip: "play playlist next"
                onClicked: Player.playNext(root.playable)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/icons/playlist_add.svg"
                toolTip: "add playlist to queue"
                onClicked: Player.addToQueue(root.playable)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/icons/library_add.svg"
                toolTip: "add to another playlist"
                onClicked: playlistMenu.openFor(root.playable)
            }
        }
    }

    TrackMenu { id: menu }
    PlaylistMenu { id: playlistMenu }

    // ---- Song list ----
    Rectangle {
        anchors.top: cover.bottom
        anchors.topMargin: 30
        anchors.left: parent.left
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: 36 + root.rightInset
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        radius: Theme.barRadius
        Behavior on anchors.rightMargin { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        color: Theme.surface

        Text {
            anchors.centerIn: parent
            visible: root.tracks.length === 0
            text: "this playlist is empty."
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontNowPlaying
        }

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.tracks
            currentIndex: -1
            onCountChanged: currentIndex = -1

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool missing: modelData.missing
                readonly property bool current: !missing && Player.currentPath === modelData.path
                readonly property bool selected: ListView.isCurrentItem
                readonly property bool hovered: rowMouse.containsMouse || (!missing && buttons.anyHovered)

                width: ListView.view.width
                height: 64

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.tabRadius
                    color: "white"
                    opacity: row.selected ? 0.1 : row.hovered ? 0.06 : 0
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: (mouse) => {
                        list.currentIndex = row.index
                        if (mouse.button === Qt.RightButton && !row.missing)
                            menu.openFor(root.playable, root.playableIndex(row.index),
                                         [row.modelData], "play from here")
                    }
                    onDoubleClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton && !row.missing)
                            Player.playTracks(root.playable, root.playableIndex(row.index))
                    }
                }

                Text { // position, or a note on the playing song
                    x: 16
                    width: 48
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: row.current ? "♪" : row.index + 1
                    color: row.current ? Theme.accent : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }

                CoverArt {
                    id: thumb
                    x: 76
                    width: 44
                    height: 44
                    anchors.verticalCenter: parent.verticalCenter
                    source: row.modelData.cover || ""
                    opacity: row.missing ? 0.4 : 1.0
                }

                Column {
                    anchors.left: thumb.right
                    anchors.leftMargin: 16
                    anchors.right: buttons.left
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: row.missing ? 0.45 : 1.0
                    Text {
                        width: parent.width
                        text: row.modelData.title
                        color: row.current ? Theme.accent : Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontNowPlaying
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: row.missing ? "missing: " + (row.modelData.path || "not a local file")
                              : [row.modelData.artist, row.modelData.album].filter(s => s).join(" · ")
                        visible: text.length > 0
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontBody
                        elide: row.missing ? Text.ElideMiddle : Text.ElideRight
                    }
                }

                TrackButtons {
                    id: buttons
                    visible: !row.missing
                    anchors.right: duration.left
                    anchors.rightMargin: 32
                    anchors.verticalCenter: parent.verticalCenter
                    playLabel: "play from here"
                    opacity: row.hovered || row.selected ? 1.0 : 0.45
                    onPlay: Player.playTracks(root.playable, root.playableIndex(row.index))
                    onPlayNext: Player.playNext([row.modelData])
                    onAddToQueue: Player.addToQueue([row.modelData])
                    onAddToPlaylist: playlistMenu.openFor([row.modelData])
                }

                Text {
                    id: duration
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    width: 56
                    horizontalAlignment: Text.AlignRight
                    text: !row.missing && row.modelData.durationMs > 0 ? root.formatTime(row.modelData.durationMs) : ""
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }
            }
        }
    }
}
