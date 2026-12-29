pragma ComponentBehavior: Bound
import QtQuick
import QtCore as Core
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Core.Settings {
        id: localSettings
        location: Core.StandardPaths.writableLocation(Core.StandardPaths.ConfigLocation) + "/graphite-panel.ini"
        category: "Weather"
    }
    property string city: ""
    property real latitude: NaN
    property real longitude: NaN
    readonly property bool configured: city.trim().length > 0 && Math.abs(latitude) <= 90 && Math.abs(longitude) <= 180
    property var forecast: null
    property var request: null
    property bool offline: false
    readonly property var current: forecast?.current
    readonly property string temperature: current ? Math.round(current.temperature_2m)+"°C" : "—"
    readonly property var condition: describe(current?.weather_code, current?.is_day)
    toolTipMainText: configured ? city + " · " + temperature : "Weather"
    toolTipSubText: !configured ? "Set your location in ~/.config/graphite-panel.ini" : (offline ? "Update unavailable · " : "") + condition[1]
    function describe(code, day) {
        const suffix = day ? "" : "-night"
        if (code === 0) return ["weather-clear"+suffix, "Clear"]
        if (code === 1) return ["weather-few-clouds"+suffix, "Mainly clear"]
        if (code === 2) return ["weather-clouds"+suffix, "Partly cloudy"]
        if (code === 3) return ["weather-overcast", "Overcast"]
        if (code === 45 || code === 48) return ["weather-fog", "Fog"]
        if (code >= 95) return ["weather-storm", "Thunderstorms"]
        if (code >= 85 || (code >= 71 && code <= 77)) return ["weather-snow", "Snow"]
        if (code >= 80) return ["weather-showers-scattered", "Showers"]
        if (code >= 61) return ["weather-showers", "Rain"]
        if (code >= 51) return ["weather-showers-scattered", "Drizzle"]
        return ["weather-none-available", offline ? "No data" : "Loading forecast…"]
    }
    function refresh() {
        if (!configured || request) return
        const xhr = new XMLHttpRequest()
        request = xhr
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr) return
            deadline.stop()
            root.request = null
            try {
                if (xhr.status !== 200) throw new Error("Network error")
                const data = JSON.parse(xhr.responseText)
                const h = data.hourly
                if (!Number.isFinite(data.current.temperature_2m) || !data.current.time ||
                    ![h.time,h.temperature_2m,h.weather_code,h.is_day].every(a => a.length >= 7 && a.slice(1,7).every(v => Number.isFinite(v)))) throw new Error("Incomplete data")
                root.forecast = data
                root.offline = false
            } catch (error) {
                root.offline = true
            }
            poll.restart()
        }
        xhr.open("GET", "https://api.open-meteo.com/v1/forecast?latitude=" + root.latitude +
                 "&longitude=" + root.longitude + "&current=temperature_2m,weather_code,is_day" +
                 "&hourly=temperature_2m,weather_code,is_day&forecast_hours=8&timeformat=unixtime&timezone=auto")
        deadline.start()
        xhr.send()
    }
    Component.onCompleted: {
        city = localSettings.value("City", "")
        latitude = parseFloat(localSettings.value("Latitude", ""))
        longitude = parseFloat(localSettings.value("Longitude", ""))
        refresh()
    }
    Timer { id: poll; interval: root.offline ? 120000 : 900000; onTriggered: root.refresh() }
    Timer {
        id: deadline
        interval: 20000
        onTriggered: {
            const old = root.request
            root.request = null
            old?.abort()
            root.offline = true
            poll.restart()
        }
    }
    onExpandedChanged: if (expanded && (offline || !current || Date.now()/1000 - current.time > 1800)) refresh()
    compactRepresentation: MouseArea {
        readonly property real panelWidth: content.implicitWidth + 14
        Layout.minimumWidth: panelWidth
        Layout.preferredWidth: panelWidth
        Layout.maximumWidth: panelWidth
        activeFocusOnTab: true
        Accessible.name: root.toolTipMainText
        Accessible.role: Accessible.Button
        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded
        property bool wasOpen
        onPressed: wasOpen = root.expanded
        onClicked: root.expanded = !wasOpen
        RowLayout {
            id: content
            anchors.centerIn: parent
            spacing: 5
            opacity: root.offline ? 0.6 : 1
            Kirigami.Icon { source: root.condition[0]; Layout.preferredWidth: 20; Layout.preferredHeight: 20 }
            PC.Label { text: root.temperature }
        }
    }
    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: 303
        Layout.preferredWidth: 336
        Layout.minimumHeight: 156
        Layout.preferredHeight: 166
        spacing: 5
        RowLayout {
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                PC.Label { text: root.configured ? root.city : "Weather"; textFormat: Text.PlainText; font.bold: true }
                PC.Label { text: root.configured ? root.condition[1] : "Set your location in"; opacity: 0.8 }
            }
            Kirigami.Icon { source: root.condition[0]; Layout.preferredWidth: 32; Layout.preferredHeight: 32 }
            PC.Label { text: root.temperature; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.5 }
        }
        Kirigami.Separator { Layout.fillWidth: true }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 3
            PC.Label {
                visible: !root.configured
                text: "~/.config/graphite-panel.ini"
                Layout.fillWidth: true
            }
            Repeater {
                model: root.forecast ? 6 : 0
                ColumnLayout {
                    id: hour
                    required property int index
                    readonly property var hours: root.forecast.hourly
                    readonly property int slot: index + 1
                    readonly property var condition: root.describe(hours.weather_code[slot], hours.is_day[slot])
                    Layout.fillWidth: true
                    Layout.preferredWidth: 48
                    spacing: 3
                    PC.Label {
                        text: Qt.formatTime(new Date(hour.hours.time[hour.slot]*1000), "h ap")
                        Layout.alignment: Qt.AlignHCenter
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        opacity: 0.8
                    }
                    Kirigami.Icon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 24; Layout.preferredHeight: 24
                        source: hour.condition[0]
                        Accessible.name: hour.condition[1]
                    }
                    PC.Label { text: Math.round(hour.hours.temperature_2m[hour.slot])+"°"; Layout.alignment: Qt.AlignHCenter }
                }
            }
        }
        RowLayout {
            PC.Label {
                Layout.fillWidth: true
                text: !root.configured ? "" : root.offline ? "Offline · retrying" : (root.current ? "As of " + Qt.formatTime(new Date(root.current.time*1000), "h:mm ap") : "Updating…")
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
            PC.Label {
                text: '<a href="https://open-meteo.com/">Weather by Open-Meteo</a>'
                onLinkActivated: link => Qt.openUrlExternally(link)
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }
    }
}
