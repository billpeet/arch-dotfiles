import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: bar
    required property var modelData
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property var active: Hyprland.activeToplevel

    screen: modelData
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.bar
    WlrLayershell.namespace: "bar"
    color: Theme.base

    RowLayout {
        id: left
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        // Stop before whatever is in the middle.
        width: Math.min(implicitWidth, (bar.width - media.width) / 2 - 18)
        spacing: 2

        BarButton {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => Quickshell.execDetached(["sh", "-c", mouse.button === Qt.LeftButton
                ? "~/.config/hypr/scripts/launcher" : "~/.config/hypr/scripts/power-menu"])
            Icon { name: "start-here-kde-symbolic" }
        }
        Desktops { monitor: bar.monitor }
        Label {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            visible: text !== ""
            text: bar.active?.workspace && bar.active.workspace === bar.monitor?.activeWorkspace ? bar.active.title : ""
            color: Theme.dim
        }
    }

    Media {
        id: media
        anchors.centerIn: parent
    }

    RowLayout {
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 2
        Weather {}
        Monitor {}
        Tray {}
        StatusIcons {}
        Clock {}
    }
}
