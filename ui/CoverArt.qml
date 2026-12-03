import QtQuick

// Album artwork, or a grey placeholder with a note when there is none.
Rectangle {
    id: root

    property url source

    color: Theme.surfaceHigh

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Text {
        anchors.centerIn: parent
        visible: img.status !== Image.Ready
        text: "♪"
        color: Theme.textSecondary
        font.pixelSize: root.height * 0.35
    }
}
