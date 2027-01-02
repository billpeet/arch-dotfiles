pragma Singleton
import QtQuick
import Quickshell

// Colours from LiquidGlass.colors, and sizes.
Singleton {
    readonly property color base: "#b81c1c1e"
    readonly property color text: "#f2f2f7"
    readonly property color dim: "#b4b4ba"
    readonly property color accent: "#0a84ff"
    readonly property color inkOnAccent: "#ffffff"
    readonly property color warn: "#febc2e"
    readonly property color bad: "#ff5f57"
    readonly property color line: "#2effffff"
    readonly property color raised: "#1affffff"
    readonly property color hover: "#24ffffff"
    readonly property string font: "Inter"
    readonly property int radius: 18
    readonly property int bar: 30
    readonly property int dock: 60
}
