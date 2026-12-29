pragma ComponentBehavior: Bound
import QtQuick
import QtCore as Core
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors 1.0 as K

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    readonly property color cpuColor: "#90c2ff"
    readonly property color ramColor: "#c4abfb"
    readonly property color gpuColor: "#7cd9bc"
    Core.Settings {
        id: localSettings
        location: Core.StandardPaths.writableLocation(Core.StandardPaths.ConfigLocation) + "/graphite-panel.ini"
        category: "Monitor"
    }
    property string network: "all"
    property string cpuName: "All cores"
    Component.onCompleted: {
        network = localSettings.value("Interface", "all")
        cpuName = localSettings.value("Processor", "All cores")
    }
    K.Sensor { id: cpu; sensorId: "cpu/all/usage" }
    K.Sensor { id: cpuTemp; sensorId: "cpu/all/averageTemperature" }
    K.Sensor { id: ram; sensorId: "memory/physical/usedPercent" }
    K.Sensor { id: usedMem; sensorId: "memory/physical/used" }
    K.Sensor { id: totalMem; sensorId: "memory/physical/total" }
    K.Sensor { id: name0; sensorId: "gpu/gpu0/name" }
    K.Sensor { id: name1; sensorId: "gpu/gpu1/name" }
    // Prefer a discrete card even when the integrated GPU is enumerated first.
    readonly property bool useSecond: !!name1.value && (!name0.value ||
        (!/GeForce|Radeon RX|Arc\b/i.test(name0.value) && /GeForce|Radeon RX|Arc\b/i.test(name1.value)))
    readonly property string gpuName: String((useSecond ? name1.value : name0.value) || "").replace(/^NVIDIA (GeForce )?/, "")
    readonly property string gpuPath: !gpuName ? "" : useSecond ? "gpu/gpu1/" : "gpu/gpu0/"
    K.Sensor { id: gpu; sensorId: root.gpuPath ? root.gpuPath+"usage" : "" }
    K.Sensor { id: gpuTemp; sensorId: root.gpuPath ? root.gpuPath+"temperature" : "" }
    K.Sensor { id: rx; sensorId: "network/"+root.network+"/download" }
    K.Sensor { id: tx; sensorId: "network/"+root.network+"/upload" }
    function read(sensor) {
        return sensor.status===K.Sensor.Status.Ready && Number.isFinite(sensor.value) && sensor.value >= 0 ? sensor.value : null
    }
    function percent(sensor) {
        const v = read(sensor)
        return v===null ? "—" : Math.round(v)+"%"
    }
    function temperature(sensor) {
        const v=read(sensor)
        return v===null ? "—" : Math.round(v)+" °C"
    }
    function rate(sensor) {
        const n=read(sensor)
        if (n===null) return "—"
        if (n<1000) return n+" B/s"
        if (n<1000000) return (n/1000).toFixed(n<100000 ? 1:0)+" kB/s"
        return (n/1000000).toFixed(1)+" MB/s"
    }
    readonly property string memoryLabel: read(usedMem)===null || read(totalMem)===null ? "Physical memory" :
        (usedMem.value/1073741824).toFixed(1)+" / "+(totalMem.value/1073741824).toFixed(1)+" GiB"
    property var history: []
    property double lastSample: 0
    function sample() {
        const now=Date.now()
        let next=history.slice(-60)
        const missing=Math.min(61,Math.round((now-lastSample)/1000)-1)
        if (lastSample>0 && missing>0) {
            for(let n=0; n<missing; n++) next.push([])
            next=next.slice(-60)
        }
        next.push([read(cpu),read(ram),read(gpu),read(rx),read(tx)])
        history=next
        lastSample=now
    }
    Timer { interval:1000; repeat:true; running:true; onTriggered:root.sample() }
    toolTipMainText: "CPU "+percent(cpu)+"   ·   RAM "+percent(ram)+"   ·   GPU "+percent(gpu)
    toolTipSubText: "CPU "+temperature(cpuTemp)+"   ·   GPU "+temperature(gpuTemp)+"\n↓ "+rate(rx)+"   ↑ "+rate(tx)
    compactRepresentation: MouseArea {
        id: toggle
        readonly property int panelWidth: 128
        Layout.minimumWidth: panelWidth
        Layout.preferredWidth: panelWidth
        Layout.maximumWidth: panelWidth
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: "System monitor. "+root.toolTipMainText
        Keys.onReturnPressed: root.expanded=!root.expanded
        Keys.onSpacePressed: root.expanded=!root.expanded
        property bool wasOpen
        onPressed: wasOpen=root.expanded
        onClicked: root.expanded=!wasOpen
        Row {
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: 3
                Trace {
                    required property int index
                    width:34; height:18
                    compact:true; points:19
                    samples:root.history
                    channel:index
                    ink:index===0?root.cpuColor:index===1?root.ramColor:root.gpuColor
                }
            }
        }
    }
    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: 300
        Layout.preferredWidth: 332
        Layout.minimumHeight: 250
        Layout.preferredHeight: 263
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            spacing: 4
            PC.Label { Layout.fillWidth:true; text:"System monitor"; font.pixelSize:14; font.weight:Font.DemiBold }
            Kirigami.Icon {source:"view-history";Layout.preferredWidth:14;Layout.preferredHeight:14;opacity:0.75}
            PC.Label { text:"Last 60 seconds";font.pixelSize:11;opacity:0.76 }
        }
        Metric {
            channel:0; history:root.history; ink:root.cpuColor
            title:"CPU"; detail:root.cpuName
            usage:root.percent(cpu); extra:root.temperature(cpuTemp)
        }
        Kirigami.Separator {Layout.fillWidth:true; opacity:0.6}
        Metric {
            channel:1; history:root.history; ink:root.ramColor
            title:"Memory"; detail:root.memoryLabel
            usage:root.percent(ram); extra:"In use"
        }
        Kirigami.Separator {Layout.fillWidth:true; opacity:0.6}
        Metric {
            channel:2; history:root.history; ink:root.gpuColor
            title:"GPU"; detail:root.gpuName || "Unavailable"
            usage:root.percent(gpu); extra:root.temperature(gpuTemp)
        }
        Kirigami.Separator { Layout.fillWidth:true }
        RowLayout {
            Layout.topMargin:8
            Layout.fillWidth:true
            PC.Label { text:root.network.startsWith("en") ? "Ethernet" : "Network"; font.pixelSize:13; font.weight:Font.DemiBold; Layout.fillWidth:true }
            PC.Label { text:root.network; font.pixelSize:11; opacity:0.76 }
        }
        RowLayout {
            Layout.topMargin:6
            Layout.fillWidth:true
            Layout.preferredHeight:28
            spacing:7
            PC.Label {text:"↓ "+root.rate(rx);color:root.cpuColor;font.pixelSize:12;Accessible.name:"Download "+root.rate(rx)}
            Trace {samples:root.history; channel:3; autoScale:true; ink:root.cpuColor; Layout.fillWidth:true; Layout.preferredHeight:25}
            PC.Label {text:"↑ "+root.rate(tx);color:root.ramColor;font.pixelSize:12;Accessible.name:"Upload "+root.rate(tx)}
            Trace {samples:root.history; channel:4; autoScale:true; ink:root.ramColor; Layout.fillWidth:true; Layout.preferredHeight:25}
        }
    }
}
