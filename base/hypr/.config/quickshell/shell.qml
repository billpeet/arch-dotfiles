//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    Notifications {}

    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Variants {
        model: Quickshell.screens
        Dock {}
    }

    // Hyprland 0.57 reports a window's desktop by number, but Quickshell 0.3 looks it up by name.
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["openwindow", "movewindowv2"].includes(event.name)) Hyprland.refreshToplevels();
            if (["custom", "focusedmonv2", "monitoraddedv2"].includes(event.name)) monitors.restart();
        }
    }
    // Look up the desktop on each screen: at the start, and when one changes on a screen that isn't in use.
    Timer { id: monitors; interval: 50; running: true; onTriggered: Hyprland.refreshMonitors() }

    // qs ipc call panel toggle <desktops|media|weather|monitor|settings|calendar>
    IpcHandler {
        target: "panel"
        function toggle(name: string): void {
            const focused = Hyprland.focusedMonitor?.name;
            Panels.toggle(name, Quickshell.screens.find(s => s.name === focused) ?? Quickshell.screens[0]);
        }
        function close(): void { Panels.close(); }
    }
    // qs ipc call shell reload
    IpcHandler {
        target: "shell"
        function reload(): void { Quickshell.reload(false); }
    }
}
