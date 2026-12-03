import QtCore
import QtQuick
import Musica.Core

// Main window. Pages: "library" (Figma Desktop - 1/3/24) and "options" (Desktop - 12…19).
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
    property string page: "library"     // "library" | "album" | "playlist" | "options"
    property bool queueOpen: false

    function openAlbum(key) {
        albumPage.albumKey = key
        window.page = "album"
    }

    function openPlaylist(path) {
        playlistPage.playlistPath = path
        window.page = "playlist"
    }

    // Asks for a name, creates the playlist and opens it.
    function newPlaylist() {
        newPlaylistPopup.ask("")
    }

    function openOptions(tab) {
        optionsPage.currentTab = tab
        window.page = "options"
    }

    Settings {
        id: appSettings
        category: "ui"
        property int startupTab: 0     // 0 = albums, 1 = playlists
        property int libraryView: 0    // 0 = grid, 1 = list
        property int playlistView: 0   // 0 = grid, 1 = list
    }

    Component.onCompleted: titleBar.currentTab = appSettings.startupTab

    Rectangle {
        id: body
        anchors.fill: parent
        color: Theme.background
        radius: window.maximized ? 0 : Theme.windowRadius

        TitleBar {
            id: titleBar
            window: window
            showTabs: window.page !== "options"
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

        // ---- Library page ----
        Item {
            id: libraryPage
            visible: window.page === "library"
            anchors.top: divider.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: playerBar.top

            readonly property bool albumsTab: titleBar.currentTab === 0
            readonly property bool hasAlbums: Library.albums.count > 0
            readonly property bool hasPlaylists: Playlists.list.length > 0
            readonly property bool empty: albumsTab ? !hasAlbums : !hasPlaylists
            readonly property bool listView: albumsTab ? appSettings.libraryView === 1
                                                       : appSettings.playlistView === 1

            Text {
                id: heading
                anchors.horizontalCenter: parent.horizontalCenter
                height: 102
                verticalAlignment: Text.AlignVCenter
                text: libraryPage.albumsTab ? "your library" : "your playlists"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontHeading
            }

            // Grid/list toggle; the icon shows the current view.
            IconButton {
                id: viewToggle
                size: 39
                y: 30
                anchors.right: parent.right
                anchors.rightMargin: 48
                source: libraryPage.listView ? "assets/icons/list.svg" : "assets/icons/view_grid.svg"
                mirror: libraryPage.listView // Figma flips the list icon horizontally
                toolTip: libraryPage.listView ? "show as grid" : "show as list"
                onClicked: {
                    if (libraryPage.albumsTab)
                        appSettings.libraryView = libraryPage.listView ? 0 : 1
                    else
                        appSettings.playlistView = libraryPage.listView ? 0 : 1
                }
            }

            // New playlist, next to the view toggle on the playlists tab.
            IconButton {
                size: 39
                y: 30
                anchors.right: viewToggle.left
                anchors.rightMargin: 24
                visible: !libraryPage.albumsTab
                source: "assets/icons/add.svg"
                toolTip: "new playlist"
                onClicked: window.newPlaylist()
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 48
                y: 80
                visible: Library.scanning && libraryPage.hasAlbums
                text: "scanning…"
                color: Theme.textSecondary
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            AlbumGrid {
                visible: libraryPage.albumsTab && libraryPage.hasAlbums && !libraryPage.listView
                anchors.top: heading.bottom
                anchors.topMargin: 41
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 120
                anchors.rightMargin: 120
                onAlbumActivated: (key) => window.openAlbum(key)
            }

            PlaylistGrid {
                visible: !libraryPage.albumsTab && libraryPage.hasPlaylists && !libraryPage.listView
                anchors.top: heading.bottom
                anchors.topMargin: 41
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 120
                anchors.rightMargin: 120
                onPlaylistActivated: (path) => window.openPlaylist(path)
                onNewPlaylist: window.newPlaylist()
            }

            PlaylistList {
                visible: !libraryPage.albumsTab && libraryPage.hasPlaylists && libraryPage.listView
                anchors.top: heading.bottom
                anchors.topMargin: 62
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                onPlaylistActivated: (path) => window.openPlaylist(path)
                onNewPlaylist: window.newPlaylist()
            }

            AlbumList {
                visible: libraryPage.albumsTab && libraryPage.hasAlbums && libraryPage.listView
                anchors.top: heading.bottom
                anchors.topMargin: 62
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                onAlbumActivated: (key) => window.openAlbum(key)
            }

            // Empty state (Figma: Desktop - 24).
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 30
                visible: libraryPage.empty
                spacing: 6

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: libraryPage.albumsTab && Library.scanning ? "scanning your music…"
                          : "you’re out of music!"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontEmptyTitle
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !Library.scanning || !libraryPage.albumsTab
                    text: "add albums or playlists in the <u>settings</u>."
                    textFormat: Text.StyledText
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontNowPlaying

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: window.openOptions(1) // files tab (shows both folders)
                    }
                }
            }
        }

        // ---- Album page ----
        AlbumPage {
            id: albumPage
            rightInset: queuePanel.open ? queuePanel.width - 12 : 0
            visible: window.page === "album"
            anchors.top: divider.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: playerBar.top
            onBack: window.page = "library"
        }

        // ---- Playlist page ----
        PlaylistPage {
            id: playlistPage
            rightInset: queuePanel.open ? queuePanel.width - 12 : 0
            visible: window.page === "playlist"
            anchors.top: divider.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: playerBar.top
            onBack: window.page = "library"
        }

        NamePopup {
            id: newPlaylistPopup
            title: "new playlist"
            confirmLabel: "create"
            validate: (name) => name.trim() ? Playlists.checkName(name) : ""
            onAccepted: (name) => {
                const error = Playlists.create(name)
                if (error)
                    toast.show(error)
                else
                    window.openPlaylist(Playlists.pathForName(name))
            }
        }

        // ---- Options page ----
        OptionsPage {
            id: optionsPage
            visible: window.page === "options"
            settings: appSettings
            anchors.top: divider.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            onBack: window.page = "library"
        }

        // Queue side panel (Figma: Desktop - 5). Starts below the page heading and
        // runs down behind the player bar, which is declared after it.
        QueuePanel {
            id: queuePanel
            open: window.queueOpen && window.page !== "options"
            y: divider.y + divider.height + 101
            height: parent.height - y
        }

        // "added to queue" pill (style of the Figma notification pills, Frame 13).
        Rectangle {
            id: toast
            property string message
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: playerBar.top
            anchors.bottomMargin: 16
            width: toastText.implicitWidth + 48
            height: 40
            radius: height / 2
            color: Theme.accent
            opacity: 0
            visible: opacity > 0
            Text {
                id: toastText
                anchors.centerIn: parent
                text: toast.message
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontBody
            }
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Timer { id: toastTimer; interval: 1800; onTriggered: toast.opacity = 0 }
            function show(text) { message = text; opacity = 1; toastTimer.restart() }
            Connections {
                target: Playlists
                function onAdded(name, count) {
                    toast.show("added " + (count === 1 ? "1 song" : count + " songs") + " to “" + name + "”")
                }
            }
            Connections {
                target: Player
                function onQueued(count, next) {
                    const what = count === 1 ? "1 song" : count + " songs"
                    toast.show(next ? "playing " + what + " next" : "added " + what + " to queue")
                }
            }
        }

        PlayerBar {
            id: playerBar
            queueOpen: queuePanel.open
            onMenuClicked: window.queueOpen = !window.queueOpen
            visible: window.page !== "options"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            radius: window.maximized ? 0 : Theme.barRadius
            onSettingsClicked: window.openOptions(0)
        }
    }

    // Keyboard shortcuts (options › hotkeys). Paused while that tab is
    // recording a new key.
    component Hotkey: Shortcut {
        required property string action
        sequence: Hotkeys.bindings[action] || ""
        enabled: !Hotkeys.recording && sequence !== ""
        context: Qt.WindowShortcut
    }
    Hotkey { action: "playPause"; onActivated: Player.toggle() }
    Hotkey { action: "next"; onActivated: Player.next() }
    Hotkey { action: "previous"; onActivated: Player.previous() }
    Hotkey { action: "forward"; onActivated: Player.seekBy(5000) }
    Hotkey { action: "back"; onActivated: Player.seekBy(-5000) }
    Hotkey { action: "volumeUp"; onActivated: Player.volume += 0.05 }
    Hotkey { action: "volumeDown"; onActivated: Player.volume -= 0.05 }
    Hotkey { action: "mute"; onActivated: Player.toggleMute() }
    Hotkey {
        action: "queue"
        enabled: !Hotkeys.recording && sequence !== "" && window.page !== "options"
        onActivated: window.queueOpen = !window.queueOpen
    }
    Hotkey { action: "options"; onActivated: window.openOptions(0) }
    Hotkey {
        action: "goBack"
        enabled: !Hotkeys.recording && sequence !== "" && window.page !== "library"
        onActivated: window.page = "library"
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
