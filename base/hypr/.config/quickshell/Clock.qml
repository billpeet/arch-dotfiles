import QtQuick
import QtQuick.Layouts
import Quickshell

BarButton {
    id: root
    name: "calendar"
    spacing: 8

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Label { text: Qt.formatDate(clock.date, "ddd d MMM"); color: Theme.dim }
    Label { text: Qt.formatTime(clock.date, "h:mm ap") }

    panel: Component {
        ColumnLayout {
            id: calendar
            property int offset: 0
            readonly property date today: clock.date
            readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
            readonly property int firstDay: Qt.locale().firstDayOfWeek
            // Blank days before the 1st.
            readonly property int lead: (month.getDay() - firstDay + 7) % 7
            spacing: 8

            RowLayout {
                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    text: Qt.formatDate(calendar.month, "MMMM yyyy")
                    font.weight: Font.DemiBold
                }
                Chip { flat: true; text: "Today"; visible: calendar.offset !== 0; onClicked: calendar.offset = 0 }
                Chip { flat: true; icon: "go-previous-symbolic"; onClicked: calendar.offset-- }
                Chip { flat: true; icon: "go-next-symbolic"; onClicked: calendar.offset++ }
            }
            GridLayout {
                columns: 7
                columnSpacing: 2
                rowSpacing: 2
                Repeater {
                    model: 7
                    Label {
                        required property int index
                        Layout.preferredWidth: 34
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().dayName((calendar.firstDay + index) % 7, Locale.ShortFormat)
                        size: 11
                        color: Theme.dim
                    }
                }
                Repeater {
                    model: 42
                    Rectangle {
                        required property int index
                        readonly property date day: new Date(calendar.month.getFullYear(), calendar.month.getMonth(), 1 - calendar.lead + index)
                        readonly property bool isToday: day.toDateString() === calendar.today.toDateString()
                        implicitWidth: 34
                        implicitHeight: 30
                        radius: 7
                        color: isToday ? Theme.accent : "transparent"
                        Label {
                            anchors.centerIn: parent
                            text: parent.day.getDate()
                            color: parent.isToday ? Theme.inkOnAccent : Theme.text
                            opacity: parent.day.getMonth() === calendar.month.getMonth() ? 1 : 0.35
                        }
                    }
                }
            }
        }
    }
}
