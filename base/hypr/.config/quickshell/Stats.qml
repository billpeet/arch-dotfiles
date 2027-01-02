pragma Singleton
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io

// Processor, memory, graphics and network use, read once a second. The graphics reading needs an NVIDIA card.
Singleton {
    id: root
    readonly property color blue: "#90c2ff"
    readonly property color purple: "#c4abfb"
    readonly property color green: "#7cd9bc"
    property string network: "all"
    property string cpuName: "All cores"
    property string gpuName: ""

    // null when there is no reading.
    property var cpu: null
    property var cpuTemp: null
    property var ram: null
    property real usedMemory: 0
    property real totalMemory: 0
    property var gpu: null
    property var gpuTemp: null
    property var down: null
    property var up: null

    // The last 61 readings of [cpu, ram, gpu, down, up]. An empty one is a gap.
    property var history: []
    property var before: null
    // The sections of the panel that show their processes.
    property var expanded: []

    function percent(value) { return value === null ? "—" : Math.round(value) + "%"; }
    function temperature(value) { return value === null ? "—" : Math.round(value) + " °C"; }
    function rate(value) {
        if (value === null) return "—";
        if (value < 1000) return Math.round(value) + " B/s";
        if (value < 1000000) return (value / 1000).toFixed(value < 100000 ? 1 : 0) + " kB/s";
        return (value / 1000000).toFixed(1) + " MB/s";
    }
    function size(value) {
        return value < 1073741824 ? Math.round(value / 1048576) + " MiB" : (value / 1073741824).toFixed(1) + " GiB";
    }
    function expand(kind) {
        expanded = expanded.includes(kind) ? expanded.filter(k => k !== kind) : [...expanded, kind];
    }
    function read(file) {
        if (!file.path.toString()) return "";
        file.reload();
        return file.text();
    }
    function number(text) {
        const value = parseFloat(text);
        return Number.isFinite(value) ? value : null;
    }

    function sample() {
        const now = { at: Date.now(), busy: 0, total: 0, down: 0, up: 0, found: false };

        // user, nice, system, idle, iowait, irq, softirq, steal
        const ticks = read(stat).split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        now.total = ticks.reduce((sum, n) => sum + n, 0);
        now.busy = now.total - ticks[3] - ticks[4];

        const memory = {};
        for (const line of read(meminfo).split("\n")) {
            const parts = line.split(/:\s+/);
            memory[parts[0]] = parseInt(parts[1]) * 1024;
        }
        totalMemory = memory.MemTotal || 0;
        usedMemory = totalMemory - (memory.MemAvailable || 0);
        ram = totalMemory ? usedMemory / totalMemory * 100 : null;

        for (const line of read(net).split("\n")) {
            const parts = line.trim().split(/:?\s+/);
            // "all" is the real network cards, as VPNs and containers go through them too.
            if (network === "all" ? !/^(en|eth|wl|ww)/.test(parts[0]) : parts[0] !== network) continue;
            now.found = true;
            now.down += Number(parts[1]);
            now.up += Number(parts[9]);
        }

        const heat = number(read(thermometer));
        cpuTemp = heat === null ? null : heat / 1000;

        // After a sleep, leave a gap and start again rather than average over it.
        const seconds = before ? (now.at - before.at) / 1000 : 0;
        const fresh = seconds > 0 && seconds < 5;
        cpu = fresh && now.total > before.total ? Math.max(0, now.busy - before.busy) / (now.total - before.total) * 100 : null;
        const speed = key => fresh && now.found && before.found ? Math.max(0, now[key] - before[key]) / seconds : null;
        down = speed("down");
        up = speed("up");
        before = now;

        const gap = Array.from({ length: Math.max(0, Math.min(61, Math.round(seconds) - 1)) }, () => []);
        history = [...history, ...gap, [cpu, ram, gpu, down, up]].slice(-61);
    }

    Settings {
        id: settings
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/graphite-panel.ini"
        category: "Monitor"
    }
    Component.onCompleted: {
        network = settings.value("Interface", "all");
        cpuName = settings.value("Processor", "All cores");
        sample();
    }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.sample() }

    FileView { id: stat; path: "/proc/stat"; blockAllReads: true }
    FileView { id: meminfo; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: net; path: "/proc/net/dev"; blockAllReads: true }
    FileView { id: thermometer; blockAllReads: true; printErrors: false }
    Process {
        running: true
        command: ["sh", "-c", "grep -lxE 'coretemp|k10temp|zenpower' /sys/class/hwmon/*/name | head -n 1"]
        stdout: StdioCollector {
            onStreamFinished: if (text) thermometer.path = text.trim().replace(/name$/, "temp1_input")
        }
    }

    Process {
        id: card
        running: true
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && exec nvidia-smi -i 0 -l 1"
            + " --query-gpu=name,utilization.gpu,temperature.gpu --format=csv,noheader,nounits"]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(", ");
                if (parts.length !== 3) return;
                root.gpuName = parts[0].replace(/^NVIDIA (GeForce )?/, "");
                root.gpu = root.number(parts[1]);
                root.gpuTemp = root.number(parts[2]);
            }
        }
        onExited: {
            root.gpu = root.gpuTemp = null;
            if (root.gpuName) retry.start();
        }
    }
    Timer { id: retry; interval: 30000; onTriggered: card.running = true }
}
