import QtQuick
import QtQuick.Controls.Basic
import Musica.Core

// Options > audio (Figma: Desktop - 13). The "input device" row is left out:
// Musica never records. Row centres at 125 + n*87, as in the general tab.
Item {
    id: root

    component Value: Text {
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontField
    }

    OptionRow {
        y: 125 - height / 2
        label: "output device"
        Dropdown {
            id: deviceBox
            readonly property var devices: Player.outputDevices
            readonly property int savedIndex: devices.findIndex(d => d.id === Player.outputDevice)
            model: devices.map(d => d.name)
            currentIndex: Math.max(0, savedIndex)
            // The chosen device is unplugged: playback uses the default meanwhile.
            displayText: savedIndex < 0 ? "not connected, using default" : currentText
            onActivated: (index) => Player.outputDevice = devices[index].id
        }
    }

    OptionRow {
        y: 212 - height / 2
        label: "global app volume"
        OptionSlider {
            id: maxSlider
            anchors.verticalCenter: parent.verticalCenter
            from: 0.1
            to: 1.0
            stepSize: 0.05
            snapMode: Slider.SnapAlways
            value: Player.globalVolume
            onMoved: Player.globalVolume = value
        }
        Value {
            x: maxSlider.width + 20
            text: Math.round(Player.globalVolume * 100) + "%"
        }
    }

    OptionRow {
        y: 299 - height / 2
        label: "crossfade?"
        OptionCheckBox {
            // Figma: right after the label (x=238 on the canvas).
            x: 238 - 551
            anchors.verticalCenter: parent.verticalCenter
            checked: Player.crossfade
            onToggled: (on) => Player.crossfade = on
        }
        Value {
            visible: !Player.crossfade
            text: "off: songs still play back to back, without gaps"
            font.pixelSize: Theme.fontBody
        }
    }

    OptionRow {
        y: 386 - height / 2
        labelX: 128
        label: "how much?"
        enabled: Player.crossfade

        // "0s ——— 5s" scale above the slider (Figma).
        Item {
            x: -8
            y: -22
            width: fadeSlider.width
            height: 28
            Text {
                id: zero
                anchors.verticalCenter: parent.verticalCenter
                text: "0s"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontField
            }
            Rectangle {
                anchors.left: zero.right
                anchors.leftMargin: 6
                anchors.right: five.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                height: 1
                color: Theme.textPrimary
            }
            Text {
                id: five
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "5s"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontField
            }
        }
        OptionSlider {
            id: fadeSlider
            x: -8
            y: 14
            width: 354
            showStop: true
            from: 0
            to: 5
            stepSize: 0.5
            snapMode: Slider.SnapAlways
            value: Player.crossfadeSeconds
            onMoved: Player.crossfadeSeconds = value
        }
        Value {
            x: fadeSlider.x + fadeSlider.width + 20
            y: fadeSlider.y + fadeSlider.height / 2 - height / 2
            anchors.verticalCenter: undefined
            text: Player.crossfadeSeconds.toFixed(1) + "s"
        }
    }
}
