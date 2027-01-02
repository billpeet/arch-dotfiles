import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// The five processes using the most of something: cpu, memory, gpu or network.
ColumnLayout {
    id: root
    required property string kind
    property var busiest: []
    spacing: 0

    function usage(process) {
        switch (kind) {
        case "cpu": return process.value.toFixed(1) + "%";
        case "memory": return Stats.size(process.value);
        case "gpu": return `${process.value}% · ${Stats.size(process.memory)}`;
        case "network": return `↓ ${Stats.rate(process.down)}   ↑ ${Stats.rate(process.up)}`;
        }
    }

    Process {
        running: true
        command: [Quickshell.env("HOME") + "/.config/hypr/scripts/processes", root.kind]
        stdout: SplitParser { onRead: line => root.busiest = JSON.parse(line) }
    }
    Label { visible: root.kind === "network"; text: "Your TCP connections only"; size: 11; color: Theme.dim }
    Repeater {
        // Always five lines, so the panel keeps its size.
        model: 5
        RowLayout {
            id: row
            required property int index
            readonly property var process: root.busiest[index] ?? null
            Layout.fillWidth: true
            Layout.preferredHeight: 21
            spacing: 6
            Label { Layout.maximumWidth: 150; text: row.process?.name ?? ""; size: 12 }
            Label { Layout.fillWidth: true; text: row.process?.detail ?? ""; size: 11; color: Theme.dim }
            Label { text: row.process ? root.usage(row.process) : ""; size: 12; color: Theme.dim }
        }
    }
}
