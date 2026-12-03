import QtQuick
import Musica.Core

// Playlists as a list, matching the album list view (Figma: Desktop - 3):
// 142px picture at x=42, name (40px) and song count / length (24px) to the
// right; 167px row pitch. Ends with a "+ new playlist" row.
ListView {
    id: root

    signal playlistActivated(string path)
    signal newPlaylist()

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: Playlists.list.concat([{ isNew: true }])

    TrackMenu { id: menu }

    function formatTotal(ms) {
        if (ms < 60000)
            return Math.round(ms / 1000) + " sec"
        const min = Math.round(ms / 60000)
        return min >= 60 ? Math.floor(min / 60) + " h " + (min % 60) + " min" : min + " min"
    }

    delegate: Item {
        id: row
        required property var modelData
        readonly property bool isNew: modelData.isNew === true

        width: ListView.view.width
        height: Theme.listRowPitch

        Rectangle { // hover highlight
            anchors.fill: parent
            anchors.leftMargin: 30
            anchors.rightMargin: 30
            anchors.bottomMargin: Theme.listRowPitch - Theme.listCoverSize - 12
            anchors.topMargin: -6
            radius: 12
            color: "white"
            opacity: hover.containsMouse ? 0.05 : 0
        }

        PlaylistCover {
            id: art
            x: 42
            visible: !row.isNew
            width: Theme.listCoverSize
            height: Theme.listCoverSize
            picture: row.isNew ? "" : row.modelData.cover
            mosaic: row.isNew ? [] : row.modelData.mosaic
        }
        Rectangle { // "+ new playlist"
            x: 42
            visible: row.isNew
            width: Theme.listCoverSize
            height: Theme.listCoverSize
            radius: Theme.tabRadius
            color: "transparent"
            border.width: 2
            border.color: hover.containsMouse ? Theme.accent : Theme.surfaceHigh
            Image {
                anchors.centerIn: parent
                width: 56; height: 56
                source: "assets/icons/add.svg"
                sourceSize: Qt.size(56, 56)
            }
        }

        Text {
            id: nameText
            x: 42 + Theme.listCoverSize + 22
            width: parent.width - x - 42
            y: (row.isNew ? 71 : 50.5) - height / 2
            text: row.isNew ? "new playlist" : row.modelData.name
            color: row.isNew ? Theme.textSecondary : Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontListTitle
            elide: Text.ElideRight
        }
        Text {
            visible: !row.isNew
            anchors.left: nameText.left
            anchors.right: nameText.right
            y: 95.5 - height / 2
            text: {
                if (row.isNew)
                    return ""
                const n = row.modelData.count
                return (n === 1 ? "1 song" : n + " songs")
                       + (row.modelData.totalMs > 0 ? " · " + root.formatTotal(row.modelData.totalMs) : "")
            }
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontNowPlaying
            elide: Text.ElideRight
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            anchors.bottomMargin: Theme.listRowPitch - Theme.listCoverSize
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (row.isNew) {
                    if (mouse.button === Qt.LeftButton)
                        root.newPlaylist()
                } else if (mouse.button === Qt.RightButton) {
                    const tracks = (Playlists.details(row.modelData.path).tracks || []).filter(t => !t.missing)
                    if (tracks.length > 0)
                        menu.openFor(tracks, 0, tracks, "play")
                } else {
                    root.playlistActivated(row.modelData.path)
                }
            }
        }
    }
}
