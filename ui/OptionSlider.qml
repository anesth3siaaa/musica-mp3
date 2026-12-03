import QtQuick
import QtQuick.Controls.Basic

// Material 3 "standard slider" as used in the Figma audio options (Desktop - 13):
// 16px track split by a 4x44 handle with 6px gaps, outer corners 16px, inner
// corners 2px; optional stop dot at the end of the inactive track.
Slider {
    id: root

    property bool showStop: false
    readonly property color activeColor: "#6750a4"   // M3 primary (Figma)
    readonly property color inactiveColor: "#e8def8" // M3 secondary-container (Figma)

    implicitWidth: 344
    implicitHeight: 44
    padding: 0

    readonly property real handleX: visualPosition * (availableWidth - handle.width)

    background: Item {
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.availableWidth
        height: 16

        Rectangle { // active track
            width: Math.max(0, root.handleX - 6)
            height: parent.height
            visible: width > 0
            color: root.activeColor
            topLeftRadius: 16; bottomLeftRadius: 16
            topRightRadius: 2; bottomRightRadius: 2
        }
        Rectangle { // inactive track
            x: root.handleX + root.handle.width + 6
            width: Math.max(0, parent.width - x)
            height: parent.height
            visible: width > 0
            color: root.inactiveColor
            topLeftRadius: 2; bottomLeftRadius: 2
            topRightRadius: 16; bottomRightRadius: 16

            Rectangle { // stop indicator
                visible: root.showStop && parent.width > 12
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 4; height: 4; radius: 2
                color: root.activeColor
            }
        }
    }

    handle: Rectangle {
        x: root.leftPadding + root.handleX + (4 - width) / 2
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.pressed ? 2 : 4
        height: 44
        radius: 2
        color: root.activeColor
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
