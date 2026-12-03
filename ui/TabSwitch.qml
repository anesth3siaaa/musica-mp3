import QtQuick

// "albums | playlists" segmented switch (Figma: Rectangle 22 + Group 7).
Item {
    id: root

    property var labels: ["albums", "playlists"]
    property int currentIndex: 0

    implicitWidth: 512
    implicitHeight: 60

    Rectangle {
        anchors.fill: parent
        radius: Theme.tabRadius
        color: Theme.surfaceHigh
    }

    // Selected half: rounded on the outer side only.
    Rectangle {
        width: root.width / root.labels.length
        height: root.height
        x: root.currentIndex * width
        color: Theme.accent
        topLeftRadius: root.currentIndex === 0 ? Theme.tabRadius : 0
        bottomLeftRadius: root.currentIndex === 0 ? Theme.tabRadius : 0
        topRightRadius: root.currentIndex === root.labels.length - 1 ? Theme.tabRadius : 0
        bottomRightRadius: root.currentIndex === root.labels.length - 1 ? Theme.tabRadius : 0
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }

    Row {
        anchors.fill: parent
        Repeater {
            model: root.labels
            delegate: Item {
                required property string modelData
                required property int index
                width: root.width / root.labels.length
                height: root.height

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBody
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.currentIndex = parent.index
                }
            }
        }
    }
}
