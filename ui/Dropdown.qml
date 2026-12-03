import QtQuick
import QtQuick.Controls.Basic

// Pill dropdown from the Figma options screen: 337x41, #d9d9d9, black 20px text.
ComboBox {
    id: root

    implicitWidth: 337
    implicitHeight: 41
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontField

    background: Rectangle {
        radius: root.height / 2
        color: Theme.field
        opacity: root.hovered ? 0.9 : 1.0
    }

    contentItem: Text {
        leftPadding: 20
        rightPadding: root.indicator.width
        text: root.displayText
        font: root.font
        color: "black"
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Image {
        x: root.width - width
        width: root.height
        height: root.height
        source: "assets/icons/dropdown_arrow.svg"
        sourceSize: Qt.size(width, height)
    }

    delegate: ItemDelegate {
        id: option
        required property int index
        required property var modelData
        width: ListView.view.width
        highlighted: root.highlightedIndex === index
        contentItem: Text {
            text: option.modelData
            font: root.font
            color: "black"
            leftPadding: 8
        }
        background: Rectangle {
            radius: 12
            color: option.highlighted ? "#c4c4c4" : "transparent"
        }
    }

    popup: Popup {
        y: root.height + 4
        width: root.width
        implicitHeight: contentItem.implicitHeight + 12
        padding: 6
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
        }
        background: Rectangle {
            radius: 20
            color: Theme.field
        }
    }
}
