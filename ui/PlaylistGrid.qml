import QtQuick
import Musica.Core

// Playlists grid (Figma: Desktop - 6…10): same cover size and spacing as the
// album grid, with the playlist name centred under each picture (up to three
// lines, as in the design).
Item {
    id: root

    signal playlistActivated(string path)
    signal newPlaylist()

    readonly property int cellW: Theme.coverSize + Theme.coverGapX
    readonly property int cellH: Theme.coverSize + Theme.captionHeight + Theme.coverGapY
    readonly property int columns: Math.max(1, Math.floor((width + Theme.coverGapX) / cellW))

    TrackMenu { id: menu }

    GridView {
        id: grid
        width: root.columns * root.cellW
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: Theme.coverGapX / 2
        cellWidth: root.cellW
        cellHeight: root.cellH
        clip: true
        topMargin: 8 // hovered tiles grow a little; don't cut them off
        boundsBehavior: Flickable.StopAtBounds
        // The playlists, then a "+ new playlist" tile.
        model: Playlists.list.concat([{ isNew: true }])

        delegate: Item {
            id: cell
            required property var modelData
            readonly property bool isNew: modelData.isNew === true

            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle { // the "+ new playlist" tile
                visible: cell.isNew
                width: Theme.coverSize
                height: Theme.coverSize
                radius: Theme.tabRadius
                color: "transparent"
                border.width: 2
                border.color: hover.containsMouse ? Theme.accent : Theme.surfaceHigh
                scale: art.scale
                Image {
                    anchors.centerIn: parent
                    width: 64; height: 64
                    source: "assets/icons/add.svg"
                    sourceSize: Qt.size(64, 64)
                }
            }

            PlaylistCover {
                id: art
                visible: !cell.isNew
                width: Theme.coverSize
                height: Theme.coverSize
                picture: cell.isNew ? "" : cell.modelData.cover
                mosaic: cell.isNew ? [] : cell.modelData.mosaic
                scale: hover.containsMouse ? 1.03 : 1.0
                Behavior on scale { NumberAnimation { duration: 120 } }
            }

            Text {
                anchors.top: art.bottom
                anchors.topMargin: 8
                width: Theme.coverSize
                horizontalAlignment: Text.AlignHCenter
                text: cell.isNew ? "new playlist" : cell.modelData.name
                color: cell.isNew ? Theme.textSecondary : Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBody
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            MouseArea {
                id: hover
                width: Theme.coverSize
                height: Theme.coverSize + Theme.captionHeight
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (cell.isNew) {
                        if (mouse.button === Qt.LeftButton)
                            root.newPlaylist()
                    } else if (mouse.button === Qt.RightButton) {
                        const tracks = (Playlists.details(cell.modelData.path).tracks || [])
                                       .filter(t => !t.missing)
                        if (tracks.length > 0)
                            menu.openFor(tracks, 0, tracks, "play")
                    } else {
                        root.playlistActivated(cell.modelData.path)
                    }
                }
            }
        }
    }
}
