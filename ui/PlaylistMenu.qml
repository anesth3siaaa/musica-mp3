import QtQuick
import QtQuick.Controls.Basic
import Musica.Core

// "add to playlist": your playlists, then "new playlist…". Used as a submenu
// of the right-click menu and on its own from the row/header buttons.
// Songs already in the chosen playlist trigger a question first.
Menu {
    id: root

    property var tracks: []

    // Opens at the mouse for the given tracks (the button use).
    function openFor(tracks) {
        root.tracks = tracks
        root.popup()
    }

    function songs(n) { return n === 1 ? "1 song" : n + " songs" }

    function addTo(path, name) {
        const list = root.tracks
        const dups = Playlists.countDuplicates(path, list)
        if (dups === 0) {
            Playlists.addTracks(path, list, false)
            return
        }
        confirm.path = path
        confirm.list = list
        confirm.all = dups === list.length
        confirm.title = "already in “" + name + "”"
        confirm.message = confirm.all
            ? (list.length === 1 ? "this song is" : "these songs are") + " already in the playlist. add "
              + (list.length === 1 ? "it" : "them") + " again?"
            : songs(dups) + " of " + songs(list.length) + " are already in the playlist."
        confirm.buttons = confirm.all ? ["cancel", "add anyway"] : ["cancel", "add all", "skip duplicates"]
        confirm.open()
    }

    title: "add to playlist"
    topPadding: 8
    bottomPadding: 8
    delegate: MenuEntry { iconSource: subMenu ? "assets/icons/library_add.svg" : "" }

    background: Rectangle {
        implicitWidth: 300
        radius: Theme.tabRadius
        color: Theme.surfaceHigh
        border.color: "#505050"
    }

    Instantiator {
        model: Playlists.list
        delegate: MenuEntry {
            required property var modelData
            text: modelData.name
            iconSource: "assets/icons/library_add.svg"
            onTriggered: root.addTo(modelData.path, modelData.name)
        }
        onObjectAdded: (index, object) => root.insertItem(index, object)
        onObjectRemoved: (index, object) => root.removeItem(object)
    }

    MenuSeparator {
        visible: Playlists.list.length > 0
        height: visible ? implicitHeight : 0
        contentItem: Rectangle { implicitHeight: 1; color: "#5a5a5a" }
    }
    MenuEntry {
        text: "new playlist…"
        iconSource: "assets/icons/add.svg"
        onTriggered: namePopup.ask("")
    }

    NamePopup {
        id: namePopup
        title: "new playlist"
        confirmLabel: "create"
        validate: (name) => name.trim() ? Playlists.checkName(name) : ""
        onAccepted: (name) => Playlists.create(name, root.tracks)
    }

    ConfirmPopup {
        id: confirm
        property string path
        property var list: []
        property bool all: false
        onChosen: (index) => {
            if (index === 0)
                return // cancel
            // "add anyway" / "add all" keep duplicates; "skip duplicates" doesn't.
            Playlists.addTracks(path, list, !all && index === 2)
        }
    }
}
