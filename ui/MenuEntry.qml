import QtQuick
import QtQuick.Controls.Basic

// A styled entry for Musica's menus: 24px icon, 16px label, accent highlight.
// Submenu entries get a "›" on the right. Hidden entries take no space.
MenuItem {
    id: item

    property url iconSource

    height: visible ? implicitHeight : 0
    implicitHeight: 44
    leftPadding: 16
    rightPadding: 16
    arrow: null
    indicator: null

    contentItem: Item {
        implicitWidth: row.implicitWidth + (item.subMenu ? 28 : 0)
        implicitHeight: 44
        Row {
            id: row
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24
                source: item.iconSource
                sourceSize: Qt.size(24, 24)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                // Long names (playlists) are cut short instead of overflowing.
                width: Math.min(implicitWidth, item.availableWidth - 36 - (item.subMenu ? 28 : 0))
                elide: Text.ElideRight
                text: item.text
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBody
            }
        }
        Text {
            visible: item.subMenu !== null
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "›"
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontField
        }
    }
    background: Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        radius: 12
        color: item.highlighted ? Theme.accent : "transparent"
    }
}
