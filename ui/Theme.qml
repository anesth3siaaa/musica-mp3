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
    readonly property color textSecondary: "#b8b8b8"

    // Radii
    readonly property real windowRadius: 41
    readonly property real barRadius: 39.5
    readonly property real tabRadius: 17

    // Typography
    readonly property string fontFamily: "Neutral Sans"
    readonly property int fontLogo: 36
    readonly property int fontHeading: 66
    readonly property int fontNowPlaying: 24
    readonly property int fontBody: 16

    // Layout
    readonly property int titleBarHeight: 79
    readonly property int playerBarHeight: 115
    readonly property int coverSize: 177
    readonly property int coverGapX: 55
    readonly property int coverGapY: 38
}
