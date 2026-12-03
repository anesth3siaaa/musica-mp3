import QtQuick

// A playlist's picture: the same-name image beside the .m3u8 if there is one,
// otherwise a Spotify-like 2x2 mosaic of the first four different album
// covers; with fewer than four, the first cover; with none, the ♪ placeholder.
Item {
    id: root

    property url picture
    property var mosaic: []

    readonly property bool useMosaic: picture.toString() === "" && mosaic.length >= 4

    CoverArt {
        anchors.fill: parent
        visible: !root.useMosaic
        source: root.picture.toString() !== "" ? root.picture
                : root.mosaic.length > 0 ? root.mosaic[0] : ""
    }

    Grid {
        anchors.fill: parent
        visible: root.useMosaic
        columns: 2
        Repeater {
            model: root.useMosaic ? root.mosaic.slice(0, 4) : []
            delegate: CoverArt {
                required property string modelData
                width: root.width / 2
                height: root.height / 2
                source: modelData
            }
        }
    }
}
