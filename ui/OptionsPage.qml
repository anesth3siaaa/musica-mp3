import QtQuick

// Options screen (Figma: Desktop - 12…19). Back chevron, "options" heading,
// tab row; "general" and "files" are functional, the rest are placeholders.
Item {
    id: root

    required property QtObject settings   // app Settings (startupTab, libraryView)
    property int currentTab: 0
    signal back()

    readonly property var tabs: ["general", "files", "audio", "hotkeys",
                                 "themes", "plugins", "updates", "credits"]

    IconButton {
        x: 36
        y: 14
        size: 75
        source: "assets/icons/chevron_backward.svg"
        onClicked: root.back()
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        height: 102
        verticalAlignment: Text.AlignVCenter
        text: "options"
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontHeading
    }

    // Tab row: 60px track, selected tab fully rounded.
    Rectangle {
        id: tabBar
        x: 36
        y: 101
        width: parent.width - 72
        height: 60
        radius: Theme.tabRadius
        color: Theme.surfaceHigh

        readonly property real tabWidth: width / root.tabs.length

        Rectangle {
            x: root.currentTab * tabBar.tabWidth
            width: tabBar.tabWidth
            height: parent.height
            radius: Theme.tabRadius
            color: Theme.accent
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }

        Row {
            Repeater {
                model: root.tabs
                delegate: Item {
                    required property string modelData
                    required property int index
                    width: tabBar.tabWidth
                    height: tabBar.height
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
                        onClicked: root.currentTab = parent.index
                    }
                }
            }
        }
    }

    Item {
        id: content
        anchors.top: tabBar.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        // general
        Item {
            anchors.fill: parent
            visible: root.currentTab === 0

            component OptionRow: Item {
                id: optionRow
                property alias label: labelText.text
                default property alias control: slot.data
                width: parent ? parent.width : 0
                height: 41
                Text {
                    id: labelText
                    x: 36
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSection
                }
                Item { id: slot; x: 551; width: 337; height: parent.height }
            }

            OptionRow {
                y: 125 - height / 2
                label: "language"
                Dropdown { model: ["english"] }
            }
            OptionRow {
                y: 212 - height / 2
                label: "startup window"
                Dropdown {
                    model: ["albums", "playlists"]
                    currentIndex: root.settings.startupTab
                    onActivated: (index) => root.settings.startupTab = index
                }
            }
        }

        OptionsFiles {
            anchors.fill: parent
            visible: root.currentTab === 1
        }

        OptionsCredits {
            anchors.fill: parent
            visible: root.currentTab === 7
        }

        Text {
            anchors.centerIn: parent
            visible: root.currentTab > 1 && root.currentTab < 7
            text: "coming soon"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontEmptyTitle
        }
    }
}
