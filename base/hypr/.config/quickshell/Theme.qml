pragma Singleton
import QtQuick
import Quickshell

// Colours and sizes. A style can replace this file from styles/<name>/hypr/.
Singleton {
    readonly property color base: "#e61a1a1a"
    readonly property color text: "#ededed"
    readonly property color dim: "#b7b7b7"
    readonly property color accent: "#94bff3"
    readonly property color inkOnAccent: "#1a1a1a"
    readonly property color warn: "#f2c585"
    readonly property color bad: "#ff9e9e"
    readonly property color line: "#24ffffff"
    readonly property color raised: "#14ffffff"
    readonly property color hover: "#24ffffff"
    readonly property string font: "Inter"
    readonly property int radius: 12
    readonly property int bar: 30
    readonly property int dock: 60
}
