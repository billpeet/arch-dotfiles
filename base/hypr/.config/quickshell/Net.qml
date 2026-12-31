pragma Singleton
import Quickshell
import Quickshell.Networking

Singleton {
    id: root
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var current: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property bool joining: wifi?.networks.values.some(n => n.state === ConnectionState.Connecting) ?? false
    readonly property string icon: wired ? "network-wired-symbolic"
        : !Networking.wifiEnabled ? "network-wireless-disabled-symbolic"
        : current ? signal(current) : "network-wireless-offline-symbolic"
    readonly property string text: wired ? "Wired" : !Networking.wifiEnabled ? "Off"
        : current?.name ?? (joining ? "Connecting…" : "Not connected")

    function signal(network) {
        const level = Math.min(4, Math.floor(network.signalStrength * 5));
        return `network-wireless-signal-${["none", "weak", "ok", "good", "excellent"][level]}-symbolic`;
    }
}
