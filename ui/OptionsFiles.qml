import QtQuick
import QtQuick.Dialogs
import Musica.Core

// Options > files (Figma: Desktop - 19). Default folders (Albums, Playlists)
// and custom folders; 64px rows on a 76px pitch.
Flickable {
    id: root

    clip: true
    contentHeight: column.height + 40
    boundsBehavior: Flickable.StopAtBounds

    component SectionHeading: Item {
        property alias text: label.text
        property real centerY: 32
        width: parent ? parent.width : 0
        height: 64
        Text {
            id: label
            x: 36
            y: parent.centerY - height / 2
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSection
        }
    }

    // One folder row: icon, then either name + path, or path only.
    component FolderRow: Item {
        id: folderRow
        property string name: ""
        property string path: ""
        property color iconColor: Theme.folder
        property bool plus: false
        property bool removable: false
        signal clicked()
        signal removeClicked()

        width: parent ? parent.width : 0
        height: 64

        FolderIcon {
            x: 36
            color: folderRow.iconColor
            plus: folderRow.plus
        }
        Text {
            x: 135
            y: (folderRow.path ? 14 : 37) - height / 2
            visible: folderRow.name.length > 0
            text: folderRow.name
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSection
        }
        Text {
            id: pathText
            x: 135
            y: (folderRow.name ? 50 : 37) - height / 2
            width: Math.min(implicitWidth, folderRow.width - 135 - 90)
            visible: folderRow.path.length > 0
            text: folderRow.path
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontField
            elide: Text.ElideMiddle
        }
        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: folderRow.clicked()
        }
        IconButton {
            visible: folderRow.removable && (rowMouse.containsMouse || hovered)
            readonly property bool hovered: removeHover.hovered
            HoverHandler { id: removeHover }
            anchors.left: pathText.right
            anchors.leftMargin: 20
            y: 37 - height / 2
            size: 24
            source: "assets/icons/close.svg"
            onClicked: folderRow.removeClicked()
        }
    }

    Column {
        id: column
        width: root.width
        topPadding: 20
        spacing: 12

        SectionHeading { text: "Default folders"; height: 69; centerY: 22 }

        FolderRow {
            name: "Albums"
            path: Library.albumsFolder
            onClicked: { dialog.target = "albums"; dialog.open() }
        }
        FolderRow {
            name: "Playlists"
            path: Library.playlistsFolder
        }

        SectionHeading { text: "Custom folders" }

        Repeater {
            model: Library.folders
            delegate: FolderRow {
                required property string modelData
                path: modelData
                removable: true
                onRemoveClicked: Library.removeFolder(modelData)
            }
        }

        FolderRow {
            name: "Add a folder"
            iconColor: Theme.folderAdd
            plus: true
            onClicked: { dialog.target = "custom"; dialog.open() }
        }
    }

    FolderDialog {
        id: dialog
        property string target: "custom"
        title: target === "albums" ? "Choose albums folder" : "Add a folder"
        onAccepted: {
            if (target === "albums")
                Library.setAlbumsFolder(selectedFolder)
            else
                Library.addFolder(selectedFolder)
        }
    }
}
