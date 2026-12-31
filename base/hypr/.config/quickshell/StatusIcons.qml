import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

// Network, Bluetooth, sound and battery. A click opens the quick settings; scrolling changes the volume.
BarButton {
    id: root
    name: "settings"
    spacing: 9
    onStepped: direction => {
        if (Audio.sink?.audio) Audio.sink.audio.volume = Math.max(0, Math.min(1, Audio.volume - direction * 0.05));
    }

    // Show the number for a moment when a key changes it.
    component Level: Label {
        property real value
        property bool ready: false
        visible: hold.running
        text: Math.round(value * 100) + "%"
        size: 12
        Component.onCompleted: settle.start()
        onValueChanged: if (ready) hold.restart()
        Timer { id: hold; interval: 1500 }
        Timer { id: settle; interval: 3000; onTriggered: parent.ready = true }
    }

    Icon { name: Net.icon }
    Icon { visible: Bluetooth.defaultAdapter?.enabled ?? false; name: "bluetooth-active-symbolic" }
    RowLayout {
        visible: bright.visible
        spacing: 4
        Icon { name: "display-brightness-symbolic" }
        Level { id: bright; value: Brightness.value }
    }
    RowLayout {
        spacing: 4
        Icon { name: Audio.icon }
        Level { value: Audio.volume }
    }
    Icon { visible: Audio.source !== null && Audio.micMuted; name: "microphone-sensitivity-muted-symbolic"; color: Theme.warn }
    RowLayout {
        visible: Battery.present
        spacing: 4
        Icon { name: Battery.icon; color: Battery.low ? Theme.bad : Theme.text }
        Label { text: Battery.percent + "%"; size: 12; color: Battery.low ? Theme.bad : Theme.text }
    }

    panel: Component { QuickSettings {} }
}
