import QtQuick
import Musica.Core

// Playlists grid (Figma: Desktop - 6…10): same cover size and spacing as the
// album grid, with the playlist name centred under each picture (up to three
// lines, as in the design).
Item {
    id: root

    signal playlistActivated(string path)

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
        boundsBehavior: Flickable.StopAtBounds
        model: Playlists.list

        delegate: Item {
            id: cell
            required property var modelData

            width: grid.cellWidth
            height: grid.cellHeight

            PlaylistCover {
                id: art
                width: Theme.coverSize
                height: Theme.coverSize
                picture: cell.modelData.cover
                mosaic: cell.modelData.mosaic
                scale: hover.containsMouse ? 1.03 : 1.0
                Behavior on scale { NumberAnimation { duration: 120 } }
            }

            Text {
                anchors.top: art.bottom
                anchors.topMargin: 8
                width: Theme.coverSize
                horizontalAlignment: Text.AlignHCenter
                text: cell.modelData.name
                color: Theme.textPrimary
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
                    if (mouse.button === Qt.RightButton) {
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
