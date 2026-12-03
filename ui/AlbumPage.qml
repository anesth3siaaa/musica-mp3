import QtQuick
import Musica.Core

// Album page: opened by clicking an album or single in the library.
// No Figma frame exists yet; built from the existing language: back chevron
// (options), big lowercase type, #272727 rounded panel (bars), accent pill (tabs).
Item {
    id: root

    property string albumKey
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
    }

    // ---- Track list panel ----
    Rectangle {
        id: panel
        anchors.top: cover.bottom
        anchors.topMargin: 30
        anchors.left: parent.left
        anchors.leftMargin: 36
        anchors.right: parent.right
        anchors.rightMargin: 36
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        radius: Theme.barRadius
        color: Theme.surface

        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.tracks

            delegate: Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: Player.currentPath === modelData.path
                readonly property bool showArtist: modelData.artist !== root.album.artist

                width: ListView.view.width
                height: 64

                Rectangle {
                    anchors.fill: parent
                    radius: Theme.tabRadius
                    color: "white"
                    opacity: rowMouse.containsMouse ? 0.06 : 0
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
                    anchors.right: duration.left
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

                Text {
                    id: duration
                    anchors.right: parent.right
                    anchors.rightMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.durationMs > 0 ? root.formatTime(row.modelData.durationMs) : ""
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontField
                }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Player.playTracks(root.tracks, row.index)
                }
            }
        }
    }
}
