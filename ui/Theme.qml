pragma Singleton
import QtQuick

// Design tokens from the Figma file (Musica-template, "Desktop - 1").
QtObject {
    // Colors
    readonly property color background: "#373737"   // window body
    readonly property color surface: "#272727"      // title bar, player bar
    readonly property color surfaceHigh: "#454545"  // tab switch track, placeholders
    readonly property color accent: "#c054ff"       // selected tab, now playing, progress
    readonly property color track: "#d9d9d9"        // progress bar background
    readonly property color divider: "#cac4d0"      // M3 outline-variant
    readonly property color textPrimary: "#ffffff"
    readonly property color textSecondary: "#aeaeae"
    readonly property color field: "#d9d9d9"        // dropdown background
    readonly property color folder: "#ffd44b"       // folder icons (options > files)
    readonly property color folderAdd: "#686454"    // "Add a folder" icon

    // Radii
    readonly property real windowRadius: 41
    readonly property real barRadius: 39.5
    readonly property real tabRadius: 17

    // Typography
    readonly property string fontFamily: "Neutral Sans" // bundled, see ui/assets/fonts
    readonly property int fontLogo: 36
    readonly property int fontHeading: 66
    readonly property int fontEmptyTitle: 48
    readonly property int fontListTitle: 40
    readonly property int fontSection: 36           // options labels / section headings
    readonly property int fontField: 20
    readonly property int fontNowPlaying: 24
    readonly property int fontBody: 16

    // Layout
    readonly property int titleBarHeight: 79
    readonly property int playerBarHeight: 115
    readonly property int coverSize: 177
    readonly property int coverGapX: 55
    readonly property int coverGapY: 38
    readonly property int captionHeight: 64        // title / album / artist under grid covers
    readonly property int listCoverSize: 142
    readonly property int listRowPitch: 167
}
