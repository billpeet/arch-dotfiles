import QtQuick
import QtQuick.Layouts
import Quickshell

BarButton {
    id: root
    name: "calendar"
    spacing: 8
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => { if (mouse.button === Qt.RightButton) Inbox.quiet = !Inbox.quiet; }

    function ago(time) {
        const minutes = Math.floor((clock.date.getTime() - time) / 60000);
        if (!time) return "";
        if (minutes < 1) return "now";
        if (minutes < 60) return `${minutes} min ago`;
        const day = new Date(time);
        return Qt.formatTime(day, "h:mm ap") + (day.toDateString() === clock.date.toDateString() ? "" : Qt.formatDate(day, ", ddd d MMM"));
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Label { text: Qt.formatDate(clock.date, "ddd d MMM"); color: Theme.dim }
    Label { text: Qt.formatTime(clock.date, "h:mm ap") }
    Icon { visible: Inbox.quiet; name: "notifications-disabled-symbolic"; color: Theme.dim }
    Rectangle {
        visible: Inbox.unread > 0
        implicitWidth: Math.max(16, count.implicitWidth + 10)
        implicitHeight: 16
        radius: 8
        color: Theme.accent
        Label { id: count; anchors.centerIn: parent; text: Inbox.unread; color: Theme.inkOnAccent; size: 11; font.weight: Font.DemiBold }
    }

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
            Component.onCompleted: Inbox.reading = true
            Component.onDestruction: Inbox.reading = false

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
                        Layout.preferredWidth: 48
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
                        implicitWidth: 48
                        implicitHeight: 30
                        color: "transparent"
                        Rectangle { visible: parent.isToday; anchors.centerIn: parent; width: 34; height: 30; radius: 7; color: Theme.accent }
                        Label {
                            anchors.centerIn: parent
                            text: parent.day.getDate()
                            color: parent.isToday ? Theme.inkOnAccent : Theme.text
                            opacity: parent.day.getMonth() === calendar.month.getMonth() ? 1 : 0.35
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }

            RowLayout {
                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: 8
                    text: Inbox.history.length ? "Notifications" : "No notifications"
                    font.weight: Font.DemiBold
                }
                Chip { flat: true; text: "Clear all"; visible: Inbox.history.length > 0; onClicked: Inbox.clear() }
                Chip {
                    text: "Do not disturb"
                    icon: "notifications-disabled-symbolic"
                    checked: Inbox.quiet
                    onClicked: Inbox.quiet = !Inbox.quiet
                }
            }
            ListView {
                id: list
                visible: count > 0
                Layout.fillWidth: true
                // Whatever the calendar leaves, so that the panel fits on a laptop screen.
                implicitHeight: Math.min(contentHeight, (root.window?.screen?.height ?? 900) - 460)
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: Inbox.history }
                delegate: NoticeCard {
                    required property var modelData
                    notice: modelData
                    width: ListView.view.width
                    color: hovered ? Theme.hover : Theme.raised
                    border { width: urgent ? 1 : 0; color: Theme.bad }
                    age: root.ago(Inbox.since(modelData))
                    onOpened: Panels.close()
                }
            }
        }
    }
}
