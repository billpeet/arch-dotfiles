pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The laptop screen's brightness, on the same curve as the brightness keys.
Singleton {
    id: root
    property string device: ""
    property real maximum: 1
    property int raw: 0
    readonly property bool present: device !== ""
    readonly property real value: Math.pow(raw / maximum, 1 / 4)

    function set(value) {
        raw = Math.round(Math.pow(value, 4) * maximum);
        Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "-e4", "-n2", "set", Math.round(value * 100) + "%"]);
    }

    Process {
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(",");
                if (parts.length < 5) return;
                root.maximum = parseInt(parts[4]);
                root.raw = parseInt(parts[2]);
                root.device = parts[0];
            }
        }
    }
    FileView {
        id: file
        path: root.present ? `/sys/class/backlight/${root.device}/brightness` : ""
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.raw = parseInt(text())
    }
}
