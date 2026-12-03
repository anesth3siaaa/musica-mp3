import QtQuick
import Musica.Core

// Album page: opened by clicking an album or single in the library.
// No Figma frame exists yet; built from the existing language: back chevron
// (options), big lowercase type, #272727 rounded panel (bars), accent pill (tabs).
Item {
    id: root

    property string albumKey
    // Width covered on the right (the open queue panel), so the track list and
    // its buttons stay reachable instead of sitting under the panel.
    property real rightInset: 0
    property var album: ({})
    signal back()

    function reload() {
        root.album = root.albumKey ? Library.albumDetails(root.albumKey) : ({})
        if (root.albumKey && !root.album.key)
            root.back() // album no longer exists (folder removed, file deleted)
    }
    onAlbumKeyChanged: reload()
    Connections {
        target: Library
        function onScanningChanged() { if (!Library.scanning) root.reload() }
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

    readonly property var tracks: album.tracks || []

    IconButton {
        id: backButton
        x: 36
        y: 14
        size: 75
        source: "assets/icons/chevron_backward.svg"
        onClicked: root.back()
    }

    // ---- Header: cover, kind, title, artist, meta, play ----
    CoverArt {
        id: cover
        x: 135
        y: 30
        width: 220
        height: 220
        source: root.album.cover || ""
    }

    Column {
        anchors.left: cover.right
        anchors.leftMargin: 40
        anchors.right: parent.right
        anchors.rightMargin: 48
        anchors.verticalCenter: cover.verticalCenter
        spacing: 6

        Text {
            text: root.album.isSingle ? "single" : "album"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
        }
        Text {
            width: parent.width
            height: 72
            verticalAlignment: Text.AlignVCenter
            text: root.album.title || ""
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontHeading
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 36
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: root.album.artist || ""
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontNowPlaying
            elide: Text.ElideRight
        }
        Text {
            text: root.tracks.length + (root.tracks.length === 1 ? " song" : " songs")
                  + " · " + root.formatTotal(root.album.totalMs || 0)
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontBody
        }
        Item { width: 1; height: 8 }
        Row {
            spacing: 20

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
                    onClicked: Player.playTracks(root.tracks, 0)
                }
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/icons/playlist_play.svg"
                toolTip: root.album.isSingle ? "play next" : "play album next"
                onClicked: Player.playNext(root.tracks)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/icons/playlist_add.svg"
                toolTip: root.album.isSingle ? "add to queue" : "add album to queue"
                onClicked: Player.addToQueue(root.tracks)
            }
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                source: "assets/icons/library_add.svg"
                toolTip: root.album.isSingle ? "add to playlist" : "add album to playlist"
                onClicked: playlistMenu.openFor(root.tracks)
            }
        }
    }

    TrackMenu { id: menu }
    PlaylistMenu { id: playlistMenu }

    // ---- Track list panel ----
    // A single click only selects a song, so a stray trackpad tap can't replace
    // the queue. Double-click, right-click or the row's buttons act on it.
    Rectangle {
        id: panel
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

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.tracks
            currentIndex: -1
            // ListView selects row 0 whenever the model loads; start with no selection.
            onCountChanged: currentIndex = -1

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: Player.currentPath === modelData.path
                readonly property bool selected: ListView.isCurrentItem
                readonly property bool showArtist: modelData.artist !== root.album.artist
                readonly property bool hovered: rowMouse.containsMouse || buttons.anyHovered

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
                        if (mouse.button === Qt.RightButton)
                            menu.openFor(root.tracks, row.index, [row.modelData], "play from here")
                    }
                    onDoubleClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton)
                            Player.playTracks(root.tracks, row.index)
                    }
                }

                Text { // track number, or a note on the playing track
                    x: 16
                    width: 48
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: row.current ? "♪" : (row.modelData.trackNo > 0 ? row.modelData.trackNo : row.index + 1)
                    color: row.current ? Theme.accent : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 80
                    anchors.right: buttons.left
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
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
                        visible: row.showArtist
                        text: row.modelData.artist
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontBody
                        elide: Text.ElideRight
                    }
                }

                TrackButtons {
                    id: buttons
                    anchors.right: duration.left
                    anchors.rightMargin: 32
                    anchors.verticalCenter: parent.verticalCenter
                    playLabel: "play from here"
                    // Always visible (dimmed) so they're discoverable without hovering.
                    opacity: row.hovered || row.selected ? 1.0 : 0.45
                    onPlay: Player.playTracks(root.tracks, row.index)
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
                    text: row.modelData.durationMs > 0 ? root.formatTime(row.modelData.durationMs) : ""
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }
            }
        }
    }
}
