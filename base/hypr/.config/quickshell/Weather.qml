import QtQuick
import QtQuick.Layouts
import Quickshell

BarButton {
    id: root
    name: "weather"
    visible: Forecast.configured
    spacing: 5
    onOpenChanged: if (open) Forecast.freshen()

    Icon { name: Forecast.condition[0]; implicitSize: 20; opacity: Forecast.offline ? 0.6 : 1 }
    Label { text: Forecast.temperature; opacity: Forecast.offline ? 0.6 : 1 }

    panel: Component {
        ColumnLayout {
            spacing: 10
            RowLayout {
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Label { text: Forecast.city; font.weight: Font.DemiBold }
                    Label { text: Forecast.condition[1]; color: Theme.dim }
                }
                Icon { name: Forecast.condition[0]; implicitSize: 32 }
                Label { text: Forecast.temperature; size: 20 }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
            RowLayout {
                spacing: 3
                Repeater {
                    model: Forecast.data ? 6 : 0
                    ColumnLayout {
                        id: hour
                        required property int index
                        readonly property var hours: Forecast.data.hourly
                        readonly property int slot: index + 1
                        spacing: 4
                        Label {
                            Layout.preferredWidth: 48
                            horizontalAlignment: Text.AlignHCenter
                            text: Qt.formatTime(new Date(hour.hours.time[hour.slot] * 1000), "h ap")
                            size: 11
                            color: Theme.dim
                        }
                        Icon {
                            Layout.alignment: Qt.AlignHCenter
                            implicitSize: 24
                            name: Forecast.describe(hour.hours.weather_code[hour.slot], hour.hours.is_day[hour.slot])[0]
                        }
                        Label { Layout.alignment: Qt.AlignHCenter; text: Math.round(hour.hours.temperature_2m[hour.slot]) + "°" }
                    }
                }
            }
            RowLayout {
                Label {
                    Layout.fillWidth: true
                    text: Forecast.offline ? "Offline, retrying" : Forecast.current
                        ? "As of " + Qt.formatTime(new Date(Forecast.current.time * 1000), "h:mm ap") : ""
                    size: 11
                    color: Theme.dim
                }
                Label {
                    textFormat: Text.StyledText
                    text: '<a href="https://open-meteo.com/">Weather by Open-Meteo</a>'
                    linkColor: Theme.accent
                    size: 11
                    onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
                }
            }
        }
    }
}
