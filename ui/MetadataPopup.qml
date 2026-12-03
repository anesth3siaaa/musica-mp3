import QtQuick
import QtQuick.Controls.Basic
import Musica.Core

// "show metadata" popup, styled after the Figma notification popups (Frame 12):
// #373737 body, 2px #2b2b2b border, 19px radius, 39px accent title bar,
// #595959 pill button. Wider than the notifications, with 14px text, so long
// tags stay readable. Values can be selected and copied.
Popup {
    id: root

    property string title: ""
    property var sections: []

    function show(track) {
        root.title = track.title || ""
        root.sections = Library.fileMetadata(track.path).sections || []
        root.open()
    }

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(560, parent ? parent.width - 80 : 560)
    height: Math.min(implicitHeight, parent ? parent.height - 120 : 600)
    modal: true
    focus: true
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    Overlay.modal: Rectangle { color: "#80000000" }

    background: Rectangle {
        radius: 19
        color: Theme.background
        border.color: "#2b2b2b"
        border.width: 2
    }

    contentItem: Column {
        id: column
        spacing: 0

        Rectangle { // title bar
            width: parent.width
            height: 39
            color: Theme.accent
            topLeftRadius: 19
            topRightRadius: 19
            Text {
                anchors.centerIn: parent
                width: parent.width - 32
                horizontalAlignment: Text.AlignHCenter
                text: "metadata"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontField
                elide: Text.ElideRight
            }
        }

        Text {
            x: 20
            width: parent.width - 40
            topPadding: 14
            bottomPadding: 4
            text: root.title
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontField
            elide: Text.ElideRight
        }

        Flickable {
            id: flick
            width: parent.width
            height: Math.min(contentHeight, (root.parent ? root.parent.height - 120 : 600) - 39 - 46 - 58)
            contentHeight: sectionsColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: flick.contentHeight > flick.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff }

            Column {
                id: sectionsColumn
                x: 20
                width: flick.width - 40
                bottomPadding: 8

                Repeater {
                    model: root.sections
                    delegate: Column {
                        id: section
                        required property var modelData
                        width: sectionsColumn.width
                        topPadding: 12
                        spacing: 4

                        Text {
                            text: section.modelData.title
                            color: Theme.accent
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontBody
                            bottomPadding: 2
                        }

                        Repeater {
                            model: section.modelData.rows
                            delegate: Row {
                                id: entry
                                required property var modelData
                                width: section.width
                                spacing: 12

                                Text {
                                    width: 120
                                    text: entry.modelData.key
                                    color: Theme.textSecondary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    elide: Text.ElideRight
                                }
                                TextEdit {
                                    width: entry.width - 132
                                    text: entry.modelData.value
                                    color: Theme.textPrimary
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    wrapMode: TextEdit.Wrap
                                    readOnly: true
                                    selectByMouse: true
                                    selectionColor: Theme.accent
                                }
                            }
                        }
                    }
                }
            }
        }

        Item { width: 1; height: 10 }

        Rectangle { // close pill (Figma: #595959, 34px, radius 17)
            x: 2
            width: parent.width - 4
            height: 34
            radius: 17
            color: closeMouse.containsMouse ? "#666666" : "#595959"
            Text {
                anchors.centerIn: parent
                text: "close"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontField
            }
            MouseArea {
                id: closeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.close()
            }
        }

        Item { width: 1; height: 2 }
    }
}
