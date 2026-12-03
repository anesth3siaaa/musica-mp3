import QtQuick

// Folder glyph from the Figma files tab (two rounded rectangles; optional "+").
Item {
    id: root

    property color color: Theme.folder
    property bool plus: false

    implicitWidth: 80
    implicitHeight: 64

    Rectangle { // tab
        width: 48.889
        height: 27.927
        radius: 8
        color: root.color
    }
    Rectangle { // body
        y: 9.31
        width: 80
        height: 54.691
        radius: 8
        color: root.color
    }
    Rectangle {
        visible: root.plus
        x: 28; y: 34
        width: 24; height: 6
        radius: 2
        color: "white"
    }
    Rectangle {
        visible: root.plus
        x: 37; y: 25
        width: 6; height: 24
        radius: 2
        color: "white"
    }
}
