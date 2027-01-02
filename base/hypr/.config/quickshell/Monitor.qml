import QtQuick
import QtQuick.Layouts

// Small graphs of processor, memory and graphics use. A click opens the last minute of each, and the network.
// Click one of those to see the processes using the most.
BarButton {
    name: "monitor"
    Trace { implicitWidth: 34; implicitHeight: 18; compact: true; points: 19; channel: 0; ink: Stats.blue }
    Trace { implicitWidth: 34; implicitHeight: 18; compact: true; points: 19; channel: 1; ink: Stats.purple }
    Trace { visible: Stats.gpuName !== ""; implicitWidth: 34; implicitHeight: 18; compact: true; points: 19; channel: 2; ink: Stats.green }

    component Divider: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }

    panel: Component {
        ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.preferredWidth: 352
                Label { Layout.fillWidth: true; text: "System monitor"; size: 14; font.weight: Font.DemiBold }
                Label { text: "Last 60 seconds"; size: 11; color: Theme.dim }
            }
            Section {
                kind: "cpu"
                Metric {
                    channel: 0
                    ink: Stats.blue
                    title: "CPU"
                    detail: Stats.cpuName
                    usage: Stats.percent(Stats.cpu)
                    extra: Stats.temperature(Stats.cpuTemp)
                }
            }
            Divider {}
            Section {
                kind: "memory"
                Metric {
                    channel: 1
                    ink: Stats.purple
                    title: "Memory"
                    detail: `${(Stats.usedMemory / 1073741824).toFixed(1)} / ${(Stats.totalMemory / 1073741824).toFixed(1)} GiB`
                    usage: Stats.percent(Stats.ram)
                    extra: "In use"
                }
            }
            Divider {}
            Section {
                kind: "gpu"
                visible: Stats.gpuName !== ""
                Metric {
                    channel: 2
                    ink: Stats.green
                    title: "GPU"
                    detail: Stats.gpuName
                    usage: Stats.percent(Stats.gpu)
                    extra: Stats.temperature(Stats.gpuTemp)
                }
            }
            Divider { visible: Stats.gpuName !== "" }
            Section {
                kind: "network"
                RowLayout {
                    Label { Layout.fillWidth: true; text: Stats.network.startsWith("en") ? "Ethernet" : "Network"; font.weight: Font.DemiBold }
                    Label { visible: Stats.network !== "all"; text: Stats.network; size: 11; color: Theme.dim }
                }
                RowLayout {
                    spacing: 7
                    // A fixed width, so the graphs don't move as the numbers change.
                    Label { Layout.preferredWidth: 74; text: "↓ " + Stats.rate(Stats.down); size: 12; color: Stats.blue }
                    Trace { Layout.fillWidth: true; implicitHeight: 25; channel: 3; autoScale: true; ink: Stats.blue }
                    Label { Layout.preferredWidth: 74; text: "↑ " + Stats.rate(Stats.up); size: 12; color: Stats.purple }
                    Trace { Layout.fillWidth: true; implicitHeight: 25; channel: 4; autoScale: true; ink: Stats.purple }
                }
            }
        }
    }
}
