import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// The quick settings panel.
ColumnLayout {
    id: root
    // Which list is open: wifi, bluetooth, output or none.
    property string list: ""
    readonly property var adapter: Bluetooth.defaultAdapter
    spacing: 10

    function run(...command) { Quickshell.execDetached(command); Panels.close(); }
    function flip(name) { list = list === name ? "" : name; }

    // A switch with its state, and an arrow that opens its list.
    component Tile: Rectangle {
        id: tile
        property string icon
        property string title
        property string state
        property bool on
        property string list
        signal toggled
        readonly property color ink: on ? Theme.inkOnAccent : Theme.text
        Layout.fillWidth: true
        Layout.preferredWidth: 174
        implicitHeight: 48
        radius: 9
        color: on ? Theme.accent : Theme.raised
        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 4 }
            spacing: 10
            Icon { name: tile.icon; color: tile.ink }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label { Layout.fillWidth: true; text: tile.title; color: tile.ink; font.weight: Font.DemiBold }
                Label { Layout.fillWidth: true; text: tile.state; color: tile.ink; opacity: 0.8; size: 11 }
            }
        }
        MouseArea { anchors.fill: parent; onClicked: tile.toggled() }
        MouseArea {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: 32
            onClicked: root.flip(tile.list)
            Icon { anchors.centerIn: parent; name: "pan-down-symbolic"; color: tile.ink; rotation: root.list === tile.list ? 180 : 0 }
        }
    }
    // A line in one of the lists.
    component Line: Rectangle {
        id: line
        property string icon
        property string title
        property string note
        property bool on: false
        signal clicked
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 7
        color: over.containsMouse ? Theme.raised : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 10
            Icon { visible: line.icon; name: line.icon; color: line.on ? Theme.accent : Theme.text }
            Label { Layout.fillWidth: true; text: line.title; color: line.on ? Theme.accent : Theme.text }
            Label { visible: text; text: line.note; color: Theme.dim; size: 11 }
        }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: line.clicked() }
    }
    component Volume: RowLayout {
        id: volume
        property string icon
        property var node
        spacing: 8
        Chip { flat: true; icon: volume.icon; onClicked: volume.node.audio.muted = !volume.node.audio.muted }
        Slider {
            Layout.fillWidth: true
            opacity: volume.node?.audio?.muted ? 0.4 : 1
            value: volume.node?.audio?.volume ?? 0
            onMoved: value => { volume.node.audio.muted = false; volume.node.audio.volume = value; }
        }
    }

    RowLayout {
        spacing: 8
        Tile {
            icon: Net.icon
            title: Net.wired ? "Network" : "Wi-Fi"
            state: Net.text
            on: Networking.wifiEnabled
            list: "wifi"
            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
        }
        Tile {
            readonly property var joined: root.adapter?.devices.values.filter(d => d.connected) ?? []
            visible: root.adapter !== null
            icon: root.adapter?.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
            title: "Bluetooth"
            state: !root.adapter?.enabled ? "Off" : joined.length > 1 ? `${joined.length} devices` : joined[0]?.name ?? "On"
            on: root.adapter?.enabled ?? false
            list: "bluetooth"
            onToggled: root.adapter.enabled = !root.adapter.enabled
        }
    }

    // Wi-Fi networks
    Flickable {
        visible: root.list === "wifi"
        Layout.fillWidth: true
        implicitHeight: Math.min(260, networks.implicitHeight)
        contentHeight: networks.implicitHeight
        clip: true
        // Look for networks only while they are on show.
        onVisibleChanged: if (Net.wifi) Net.wifi.scannerEnabled = visible
        Component.onDestruction: if (Net.wifi) Net.wifi.scannerEnabled = false

        ColumnLayout {
            id: networks
            width: parent.width
            spacing: 1
            Repeater {
                model: ScriptModel {
                    values: [...(Net.wifi?.networks.values ?? [])].filter(n => n.name)
                        .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength)
                }
                ColumnLayout {
                    id: entry
                    required property var modelData
                    readonly property bool open: [WifiSecurityType.Open, WifiSecurityType.Owe].includes(modelData.security)
                    readonly property bool password: [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(modelData.security)
                    property bool asking: false
                    property string problem: ""
                    Layout.fillWidth: true
                    spacing: 4

                    Connections {
                        target: entry.modelData
                        function onConnectionFailed(reason) {
                            const secret = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout;
                            entry.asking = secret && entry.password;
                            entry.problem = secret ? "Wrong password" : "Could not connect";
                        }
                    }
                    Line {
                        icon: Net.signal(entry.modelData)
                        title: entry.modelData.name
                        on: entry.modelData.connected
                        note: entry.modelData.state === ConnectionState.Connecting ? "Connecting…"
                            : entry.modelData.connected ? "Connected" : entry.problem
                            || (entry.modelData.known ? "Saved" : entry.open ? "Open" : "")
                        onClicked: {
                            entry.problem = "";
                            if (entry.modelData.connected) entry.modelData.disconnect();
                            else if (entry.modelData.known || entry.open) entry.modelData.connect();
                            else if (entry.password) entry.asking = !entry.asking;
                            // Work networks with a user name need the full settings page.
                            else root.run("systemsettings", "kcm_networkmanagement");
                        }
                    }
                    RowLayout {
                        visible: entry.asking
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        Layout.bottomMargin: 6
                        spacing: 6
                        onVisibleChanged: if (visible) field.forceActiveFocus()
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: 7
                            color: Theme.raised
                            border { width: 1; color: field.activeFocus ? Theme.accent : Theme.line }
                            TextInput {
                                id: field
                                anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                echoMode: TextInput.Password
                                color: Theme.text
                                selectionColor: Theme.accent
                                font { family: Theme.font; pixelSize: 13 }
                                onAccepted: join.clicked()
                                Label { visible: !field.text; anchors.verticalCenter: parent.verticalCenter; text: "Password"; color: Theme.dim }
                            }
                        }
                        Chip {
                            id: join
                            text: "Connect"
                            enabled: field.text.length >= 8
                            onClicked: {
                                if (!enabled) return;
                                entry.asking = false;
                                entry.problem = "";
                                entry.modelData.connectWithPsk(field.text);
                                field.clear();
                            }
                        }
                    }
                }
            }
        }
    }

    // Paired Bluetooth devices
    ColumnLayout {
        visible: root.list === "bluetooth"
        spacing: 1
        Repeater {
            model: root.adapter?.devices.values.filter(d => d.paired) ?? []
            Line {
                required property var modelData
                icon: "bluetooth-active-symbolic"
                title: modelData.name
                on: modelData.connected
                note: modelData.state === BluetoothDeviceState.Connecting ? "Connecting…"
                    : modelData.connected && modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%"
                    : modelData.connected ? "Connected" : ""
                onClicked: modelData.connected = !modelData.connected
            }
        }
        Line { title: "Add a device…"; onClicked: root.run("systemsettings", "kcm_bluetooth") }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }

    RowLayout {
        spacing: 2
        Volume { Layout.fillWidth: true; icon: Audio.icon; node: Audio.sink }
        Chip { flat: true; icon: "pan-down-symbolic"; onClicked: root.flip("output") }
    }
    ColumnLayout {
        visible: root.list === "output"
        spacing: 1
        Repeater {
            model: Audio.sinks
            Line {
                required property var modelData
                icon: "audio-speakers-symbolic"
                title: Audio.label(modelData)
                on: modelData === Audio.sink
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }
    Volume {
        visible: Audio.source !== null
        icon: Audio.micMuted ? "microphone-sensitivity-muted-symbolic" : "microphone-sensitivity-high-symbolic"
        node: Audio.source
    }
    RowLayout {
        visible: Brightness.present
        spacing: 8
        Item { implicitWidth: 28; implicitHeight: 28; Icon { anchors.centerIn: parent; name: "display-brightness-symbolic" } }
        Slider { Layout.fillWidth: true; value: Brightness.value; onMoved: value => Brightness.set(value) }
    }

    RowLayout {
        spacing: 6
        uniformCellSizes: true
        Repeater {
            model: [
                { profile: PowerProfile.PowerSaver, icon: "power-profile-power-saver-symbolic", text: "Saver" },
                { profile: PowerProfile.Balanced, icon: "power-profile-balanced-symbolic", text: "Balanced" },
                { profile: PowerProfile.Performance, icon: "power-profile-performance-symbolic", text: "Performance" }
            ].filter(p => p.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile)
            Chip {
                required property var modelData
                Layout.fillWidth: true
                icon: modelData.icon
                text: modelData.text
                checked: PowerProfiles.profile === modelData.profile
                onClicked: PowerProfiles.profile = modelData.profile
            }
        }
    }

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }

    RowLayout {
        spacing: 4
        Label { Layout.fillWidth: true; Layout.leftMargin: 4; text: Battery.text; color: Theme.dim; size: 12 }
        Chip { flat: true; icon: "preferences-system-symbolic"; onClicked: root.run("systemsettings") }
        Chip { flat: true; icon: "system-lock-screen-symbolic"; onClicked: root.run("loginctl", "lock-session") }
        Chip { flat: true; icon: "system-shutdown-symbolic"; onClicked: root.run("sh", "-c", "~/.config/hypr/scripts/power-menu") }
    }
}
