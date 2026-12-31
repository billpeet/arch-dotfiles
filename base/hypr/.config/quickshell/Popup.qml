import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The panel below a bar button, or above something in the dock. Escape or a click elsewhere closes it.
PanelWindow {
    id: popup
    required property var button
    property bool above: false
    readonly property string name: button.name
    readonly property real centre: button.mapToItem(null, button.width / 2, 0).x

    screen: button.window?.screen ?? null
    anchors { top: !above; bottom: above; left: true }
    margins {
        top: 6
        bottom: Theme.dock + 12
        left: Math.max(6, Math.min((screen?.width ?? 0) - implicitWidth - 6, centre - implicitWidth / 2))
    }
    exclusiveZone: 0
    WlrLayershell.namespace: "panel"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    implicitWidth: loader.implicitWidth + 28
    implicitHeight: loader.implicitHeight + 28
    color: "transparent"

    HyprlandFocusGrab {
        active: true
        windows: [popup, popup.button.window].filter(Boolean)
        onCleared: if (Panels.open === popup.name) Panels.close()
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.base
        border { width: 1; color: Theme.line }

        FocusScope {
            anchors { fill: parent; margins: 14 }
            focus: true
            Keys.onEscapePressed: Panels.close()
            Loader {
                id: loader
                focus: true
                sourceComponent: popup.button.panel
            }
        }
    }
}
