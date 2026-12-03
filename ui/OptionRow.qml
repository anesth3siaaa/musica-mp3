import QtQuick

// One options row (Figma: Desktop - 12/13): 36px label on the left, control
// slot at x=551 (337px wide, the dropdown width). Put the control inside.
Item {
    id: root

    property alias label: labelText.text
    property real labelX: 36
    default property alias control: slot.data

    width: parent ? parent.width : 0
    height: 41
    opacity: enabled ? 1.0 : 0.4

    Text {
        id: labelText
        x: root.labelX
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSection
    }
    Item { id: slot; x: 551; width: 337; height: parent.height }
}
