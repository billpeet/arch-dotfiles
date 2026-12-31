import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// An icon from the icon theme. Symbolic ones are drawn in `color`.
IconImage {
    property string name
    property color color: Theme.text
    readonly property bool symbolic: name.endsWith("-symbolic")

    implicitSize: 16
    source: name ? Quickshell.iconPath(name, true) : ""
    layer.enabled: symbolic
    layer.effect: MultiEffect {
        brightness: 1
        colorization: 1
        colorizationColor: color
    }
}
