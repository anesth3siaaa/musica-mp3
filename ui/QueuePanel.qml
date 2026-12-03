import QtQuick
import Musica.Core

// Queue side panel (Figma: Desktop - 5, "Group 2"): 303px wide, #272727,
// 36px top corners, attached to the right edge and running down behind the
// player bar. Songs already played are dimmed; the current one is in accent.
Rectangle {
    id: root

    property bool open: false
    property real bottomInset: Theme.playerBarHeight // covered by the player bar

    width: 303
    color: Theme.surface
    topLeftRadius: 36
    topRightRadius: 36

    // Slide in from the right edge.
    x: parent ? (open ? parent.width - width : parent.width) : 0
    visible: x < (parent ? parent.width : 0)
    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // Swallow clicks so they don't reach the content underneath.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    Text {
        id: heading
        x: 24
        y: 20
        text: "queue"
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontNowPlaying
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: heading.verticalCenter
        visible: Player.currentIndex >= 0 && Player.currentIndex + 1 < Player.queue.length
        text: "clear"
        color: clearMouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontBody
        MouseArea {
            id: clearMouse
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Player.clearUpcoming()
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 120
        width: parent.width - 48
        visible: Player.queue.length === 0
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "nothing queued.\nright-click a song, or use its buttons, to add it here."
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontBody
    }

    ListView {
        id: list
        anchors.top: heading.bottom
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bottomInset + 8
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: Player.queue

        // Keep the current song in view when it changes or the panel opens.
        function showCurrent() {
            if (Player.currentIndex >= 0)
                positionViewAtIndex(Player.currentIndex, ListView.Beginning)
        }
        Connections {
            target: Player
            function onCurrentChanged() { list.showCurrent() }
        }
        Connections {
            target: root
            function onOpenChanged() { if (root.open) list.showCurrent() }
        }

        delegate: Item {
            id: row
            required property var modelData
            required property int index
            readonly property bool current: index === Player.currentIndex
            readonly property bool played: index < Player.currentIndex

            width: ListView.view.width
            height: 60
            opacity: played ? 0.45 : 1.0

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: "white"
                opacity: rowMouse.containsMouse ? 0.06 : 0
            }

            CoverArt {
                id: art
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                source: row.modelData.cover || ""
            }

            Column {
                anchors.left: art.right
                anchors.leftMargin: 12
                anchors.right: remove.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    text: row.modelData.title
                    color: row.current ? Theme.accent : Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBody
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: row.modelData.artist
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Player.jumpTo(row.index)
            }

            IconButton {
                id: remove
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                size: 20
                toolTip: "remove from queue"
                source: "assets/icons/close.svg"
                opacity: rowMouse.containsMouse || hovered ? 1 : 0
                onClicked: Player.removeAt(row.index)
            }
        }
    }
}
