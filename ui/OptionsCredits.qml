import QtQuick

// Options > credits (Figma: Desktop - 18), adjusted to the project as it is:
// MIT license (the repo's LICENSE), the real font/icon/library credits from
// CREDITS.md, and no placeholder rows for people who aren't named yet.
Item {
    id: root

    readonly property url repositoryUrl: "https://github.com/anesth3siaaa/musica-mp3"
    readonly property string signature:
        "made with <font color=\"#c93b3b\">&lt;3</font> by ane and the community"
    // At small window sizes the signature moves from the bottom-right corner to
    // the end of the scrolling column, so it never overlaps the GitHub panel.
    readonly property bool signatureInCorner:
        githubPanel.y + githubPanel.height + 24 < signatureText.y

    component Heading: Text {
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontHeading
        height: 72
        verticalAlignment: Text.AlignVCenter
    }
    component Line: Text {
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontNowPlaying
        width: parent ? parent.width : implicitWidth
        wrapMode: Text.Wrap
        lineHeight: 40
        lineHeightMode: Text.FixedHeight
    }

    // ---- Left: credits + special thanks ----
    Flickable {
        id: flick
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: githubPanel.left
        anchors.leftMargin: 36
        anchors.rightMargin: 40
        contentHeight: column.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column
            width: flick.width
            topPadding: 80

            Heading { text: "credits" }
            Line { text: "Fonts: Neutral Sans by Barry Shawn" }
            Line { text: "Icons: Material Symbols by Google" }
            Line { text: "Built with: Qt 6, FFmpeg, SQLite" }
            Line { text: "License: MIT" }
            Line { text: "Hosting and repository: GitHub" }
            Line { text: "Version: " + Qt.application.version; color: Theme.textSecondary }

            // Push "special thanks" towards the bottom when there's room.
            Item {
                width: 1
                height: Math.max(48, flick.height - 80 - 72 - 6 * 40 - 72 - 4 * 28 - 40)
            }

            Heading { text: "special thanks" }
            Repeater {
                model: ["Barry Shawn, for Neutral Sans", "the contributors", "github", "and you, of course"]
                delegate: Line {
                    required property string modelData
                    text: modelData
                    lineHeight: 28
                }
            }
            Item { width: 1; height: 24 }
            Text {
                visible: !root.signatureInCorner
                textFormat: Text.StyledText
                text: root.signature
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontField
                bottomPadding: 24
            }
        }
    }

    // ---- Right: GitHub panel ----
    Column {
        id: githubPanel
        anchors.right: parent.right
        anchors.rightMargin: 36
        y: 46
        width: 280
        spacing: 16

        Image {
            // 221px as in Figma; smaller when the window is short.
            readonly property real side: Math.max(96, Math.min(221, root.height - 46 - 220))
            anchors.horizontalCenter: parent.horizontalCenter
            width: side
            height: side
            source: "assets/images/github.png"
            sourceSize: Qt.size(221, 221)
            fillMode: Image.PreserveAspectFit
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "check out the github repository to report bugs, contribute or fork the project!"
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontField
            lineHeight: 20
            lineHeightMode: Text.FixedHeight
        }
        Rectangle { // "open repository" (Figma: 280x67, accent, radius 17, 32px text)
            width: parent.width
            height: 67
            radius: Theme.tabRadius
            color: repoMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent
            Text {
                anchors.centerIn: parent
                text: "open repository"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: 32
            }
            MouseArea {
                id: repoMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally(root.repositoryUrl)
            }
        }
    }

    // ---- Bottom right: signature ----
    Text {
        id: signatureText
        visible: root.signatureInCorner
        anchors.right: parent.right
        anchors.rightMargin: 36
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        textFormat: Text.StyledText
        text: root.signature
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontField
    }
}
