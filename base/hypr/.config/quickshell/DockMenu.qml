import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland

// The right-click menu of an app in the dock.
ColumnLayout {
    id: root
    required property string app
    readonly property var entry: Apps.entry(app)
    readonly property var windows: Apps.windows[app] ?? []
    readonly property bool opensMore: entry?.actions.some(a => a.id === "new-window") ?? false
    // "Open" already does this when there are no windows.
    readonly property var actions: entry?.actions.filter(a => windows.length || a.id !== "new-window") ?? []
    readonly property bool pinned: Apps.pinned.includes(app)
    spacing: 2

    component Rule: Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        implicitHeight: 1
        color: Theme.line
    }

    Repeater {
        model: root.windows
        Choice {
            required property var modelData
            title: modelData.title || Apps.title(root.app)
            note: modelData.workspace?.name.replace("special:hidden", "Hidden") ?? ""
            on: modelData === Hyprland.activeToplevel
            onClicked: { Panels.close(); Apps.focus(modelData); }
        }
    }
    Rule { visible: root.windows.length > 0 }
    Choice {
        visible: root.entry !== null && !(root.windows.length && root.opensMore)
        title: root.windows.length ? "Open again" : "Open"
        onClicked: { Panels.close(); Apps.launch(root.app); }
    }
    Repeater {
        model: root.actions
        Choice {
            required property var modelData
            title: modelData.name
            onClicked: { Panels.close(); Apps.launch(root.app, modelData); }
        }
    }
    Rule { visible: root.entry !== null }
    Choice {
        visible: root.entry !== null
        Layout.minimumWidth: 180
        title: root.pinned ? "Remove from dock" : "Keep in dock"
        onClicked: { Panels.close(); Apps.pin(root.app, !root.pinned); }
    }
    Choice {
        visible: root.windows.length > 0
        title: root.windows.length > 1 ? `Close ${root.windows.length} windows` : "Close"
        onClicked: { Panels.close(); Apps.close(root.app); }
    }
}
