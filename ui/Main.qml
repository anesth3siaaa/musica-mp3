import QtQuick
import QtQuick.Dialogs
import Musica.Core

// Main window — Figma "Desktop - 1" (your library, grid view).
Window {
    id: window

    width: Math.min(1440, Screen.desktopAvailableWidth * 0.9)
    height: Math.min(1024, Screen.desktopAvailableHeight * 0.9)
    minimumWidth: 900
    minimumHeight: 600
    visible: true
    title: "Musica"
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint

    readonly property bool maximized: visibility === Window.Maximized

    Rectangle {
        id: body
        anchors.fill: parent
        color: Theme.background
        radius: window.maximized ? 0 : Theme.windowRadius

        TitleBar {
            id: titleBar
            window: window
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
        }

        Rectangle { // M3 Horizontal/Full-width divider
            id: divider
            anchors.top: titleBar.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.divider
        }

        Text {
            id: heading
            anchors.top: divider.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            height: 102
            verticalAlignment: Text.AlignVCenter
            text: titleBar.currentTab === 0 ? "your library" : "your playlists"
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontHeading
        }

        // View toggle (grid/list). Only grid exists in step 01.
        IconButton {
            size: 39
            anchors.top: divider.bottom
            anchors.topMargin: 30
            anchors.right: parent.right
            anchors.rightMargin: 48
            source: "assets/icons/view_grid.svg"
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 48
            anchors.verticalCenter: heading.verticalCenter
            anchors.verticalCenterOffset: 34
            visible: Library.scanning
            text: "scanning…"
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: 13
        }

        AlbumGrid {
            id: albumGrid
            visible: titleBar.currentTab === 0 && Library.albums.count > 0
            anchors.top: heading.bottom
            anchors.topMargin: 41
            anchors.bottom: playerBar.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 120
            anchors.rightMargin: 120
            onAlbumActivated: (key) => Player.playTracks(Library.tracksForAlbum(key), 0)
        }

        // Empty states
        Column {
            anchors.centerIn: albumGrid
            spacing: 24
            visible: !albumGrid.visible

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: titleBar.currentTab === 1
                      ? "playlists are coming soon"
                      : (Library.scanning ? "scanning your music…" : "no music yet")
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontNowPlaying
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: titleBar.currentTab === 0 && !Library.scanning
                width: 256
                height: 60
                radius: Theme.tabRadius
                color: addMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent

                Text {
                    anchors.centerIn: parent
                    text: "add music folder"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontBody
                }
                MouseArea {
                    id: addMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: folderDialog.open()
                }
            }
        }

        PlayerBar {
            id: playerBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            radius: window.maximized ? 0 : Theme.barRadius
            // Settings screen comes later; for now it adds a music folder.
            onSettingsClicked: folderDialog.open()
        }
    }

    FolderDialog {
        id: folderDialog
        title: "Add music folder"
        onAccepted: Library.addFolder(selectedFolder)
    }

    // Space toggles playback.
    Shortcut {
        sequence: "Space"
        onActivated: Player.toggle()
    }

    // Edge/corner resize handles for the frameless window.
    component ResizeHandle: MouseArea {
        required property int edges
        hoverEnabled: true
        enabled: !window.maximized
        onPressed: window.startSystemResize(edges)
    }
    readonly property int grip: 6
    ResizeHandle { edges: Qt.LeftEdge;   cursorShape: Qt.SizeHorCursor; x: 0; y: grip; width: grip; height: parent.height - 2 * grip }
    ResizeHandle { edges: Qt.RightEdge;  cursorShape: Qt.SizeHorCursor; x: parent.width - grip; y: grip; width: grip; height: parent.height - 2 * grip }
    ResizeHandle { edges: Qt.TopEdge;    cursorShape: Qt.SizeVerCursor; x: grip; y: 0; width: parent.width - 2 * grip; height: grip }
    ResizeHandle { edges: Qt.BottomEdge; cursorShape: Qt.SizeVerCursor; x: grip; y: parent.height - grip; width: parent.width - 2 * grip; height: grip }
    ResizeHandle { edges: Qt.TopEdge | Qt.LeftEdge;     cursorShape: Qt.SizeFDiagCursor; x: 0; y: 0; width: grip * 2; height: grip * 2 }
    ResizeHandle { edges: Qt.BottomEdge | Qt.RightEdge; cursorShape: Qt.SizeFDiagCursor; x: parent.width - grip * 2; y: parent.height - grip * 2; width: grip * 2; height: grip * 2 }
    ResizeHandle { edges: Qt.TopEdge | Qt.RightEdge;    cursorShape: Qt.SizeBDiagCursor; x: parent.width - grip * 2; y: 0; width: grip * 2; height: grip * 2 }
    ResizeHandle { edges: Qt.BottomEdge | Qt.LeftEdge;  cursorShape: Qt.SizeBDiagCursor; x: 0; y: parent.height - grip * 2; width: grip * 2; height: grip * 2 }
}
