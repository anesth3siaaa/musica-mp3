import QtQuick
import Musica.Core

// Album cover grid (Figma: Rectangle 4–18). 177px covers, 55px column gap, 38px row gap,
// centered horizontally; the column count follows the window width.
Item {
    id: root

    signal albumActivated(string albumKey)

    readonly property int cellW: Theme.coverSize + Theme.coverGapX
    readonly property int cellH: Theme.coverSize + Theme.coverGapY
    readonly property int columns: Math.max(1, Math.floor((width + Theme.coverGapX) / cellW))

    GridView {
        id: grid
        width: root.columns * root.cellW
        height: parent.height
        anchors.horizontalCenter: parent.horizontalCenter
        // GridView pads each cell on the right; shift so the visual block is centered.
        anchors.horizontalCenterOffset: Theme.coverGapX / 2
        cellWidth: root.cellW
        cellHeight: root.cellH
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: Library.albums

        delegate: Item {
            id: cell
            required property string albumKey
            required property string title
            required property string artist
            required property url cover

            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                id: frame
                width: Theme.coverSize
                height: Theme.coverSize
                color: Theme.surfaceHigh
                scale: hover.containsMouse ? 1.03 : 1.0
                Behavior on scale { NumberAnimation { duration: 120 } }

                Image {
                    id: art
                    anchors.fill: parent
                    source: cell.cover
                    sourceSize: Qt.size(Theme.coverSize * 2, Theme.coverSize * 2)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }

                // Placeholder text when there is no artwork.
                Column {
                    visible: art.status !== Image.Ready
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4
                    Text {
                        width: parent.width
                        text: cell.title
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontBody
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        text: cell.artist
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.albumActivated(cell.albumKey)
                }
            }
        }
    }
}
