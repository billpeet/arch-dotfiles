pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// The battery. It also gives the low battery warnings that Plasma would.
Singleton {
    id: root
    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.ready && device.isLaptopBattery
    readonly property int percent: present ? Math.round(device.percentage * 100) : 100
    readonly property bool plugged: !UPower.onBattery
    readonly property bool low: present && !plugged && percent <= 20
    readonly property string icon: {
        const level = Math.round(percent / 10) * 10;
        if (level === 100 && plugged) return "battery-level-100-charged-symbolic";
        return `battery-level-${level}${plugged ? "-charging" : ""}-symbolic`;
    }
    readonly property string text: {
        if (!present) return "Plugged in";
        const left = plugged ? device.timeToFull : device.timeToEmpty;
        const minutes = Math.round(left / 60);
        const time = minutes >= 60 ? `${Math.floor(minutes / 60)} h ${minutes % 60} min` : `${minutes} min`;
        if (plugged) return `${percent}% · ` + (device.state === UPowerDeviceState.Charging
            ? (minutes > 0 ? `full in ${time}` : "charging") : "plugged in");
        return `${percent}%` + (minutes > 0 ? ` · ${time} left` : "");
    }

    // The lowest level already warned about since it was last plugged in.
    property int warned: 100
    function check() {
        if (!present) return;
        if (plugged) { warned = 100; return; }
        const level = [5, 10, 20].find(l => percent <= l);
        if (!level || level >= warned) return;
        warned = level;
        Quickshell.execDetached(["notify-send", "-a", "Battery", "-i", "battery-caution", "-u", level > 10 ? "normal" : "critical",
            "-h", "string:x-canonical-private-synchronous:battery", "Battery low", text]);
    }
    // Later, so that `text` is up to date.
    onPercentChanged: Qt.callLater(check)
    onPluggedChanged: Qt.callLater(check)
    onPresentChanged: Qt.callLater(check)
}
