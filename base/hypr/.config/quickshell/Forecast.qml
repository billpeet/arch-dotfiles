pragma Singleton
import QtQuick
import QtCore
import Quickshell

// Weather from Open-Meteo, for the place in ~/.config/graphite-panel.ini (the Plasma widget uses it too).
Singleton {
    id: root
    property string city: ""
    property real latitude: NaN
    property real longitude: NaN
    readonly property bool configured: city !== "" && Math.abs(latitude) <= 90 && Math.abs(longitude) <= 180
    property var data: null
    property var request: null
    property bool offline: false
    readonly property var current: data?.current ?? null
    readonly property string temperature: current ? Math.round(current.temperature_2m) + "°C" : "—"
    readonly property var condition: describe(current?.weather_code, current?.is_day)

    function describe(code, day) {
        const night = day ? "" : "-night";
        if (code === 0) return ["weather-clear" + night, "Clear"];
        if (code === 1) return ["weather-few-clouds" + night, "Mainly clear"];
        if (code === 2) return ["weather-clouds" + night, "Partly cloudy"];
        if (code === 3) return ["weather-overcast", "Overcast"];
        if (code === 45 || code === 48) return ["weather-fog", "Fog"];
        if (code >= 95) return ["weather-storm", "Thunderstorms"];
        if (code >= 85 || (code >= 71 && code <= 77)) return ["weather-snow", "Snow"];
        if (code >= 80) return ["weather-showers-scattered", "Showers"];
        if (code >= 61) return ["weather-showers", "Rain"];
        if (code >= 51) return ["weather-showers-scattered", "Drizzle"];
        return ["weather-none-available", offline ? "No data" : "Loading…"];
    }
    // Refresh if the last reading is old, for example after a sleep.
    function freshen() {
        if (offline || !current || Date.now() / 1000 - current.time > 1800) refresh();
    }
    function finish(data) {
        deadline.stop();
        request = null;
        if (data) root.data = data;
        offline = !data;
        poll.restart();
    }
    function refresh() {
        if (!configured || request) return;
        const xhr = new XMLHttpRequest();
        request = xhr;
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr) return;
            let data = null;
            try {
                data = xhr.status === 200 ? JSON.parse(xhr.responseText) : null;
                if (!Number.isFinite(data?.current?.temperature_2m) || !(data.hourly.time.length >= 7)) data = null;
            } catch (error) { data = null; }
            root.finish(data);
        };
        xhr.open("GET", `https://api.open-meteo.com/v1/forecast?latitude=${latitude}&longitude=${longitude}`
            + "&current=temperature_2m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day"
            + "&forecast_hours=8&timeformat=unixtime&timezone=auto");
        deadline.start();
        xhr.send();
    }

    Settings {
        id: settings
        location: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/graphite-panel.ini"
        category: "Weather"
    }
    Component.onCompleted: {
        city = String(settings.value("City", "")).trim();
        latitude = parseFloat(settings.value("Latitude", ""));
        longitude = parseFloat(settings.value("Longitude", ""));
        refresh();
    }
    Timer { id: poll; interval: root.offline ? 120000 : 900000; onTriggered: root.refresh() }
    Timer {
        id: deadline
        interval: 20000
        onTriggered: {
            const old = root.request;
            root.finish(null);
            old?.abort();
        }
    }
}
