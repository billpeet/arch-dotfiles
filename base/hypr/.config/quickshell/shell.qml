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
        }
    }

    // qs ipc call panel toggle <desktops|media|weather|settings|calendar>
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
