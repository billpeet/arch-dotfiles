import QtQuick
import QtQuick.Layouts

// One line of the system monitor: a name, a graph and the latest reading.
RowLayout {
    id: metric
    required property int channel
    required property color ink
    required property string title
    required property string detail
    required property string usage
    required property string extra
    spacing: 11
    Layout.fillWidth: true

    ColumnLayout {
        Layout.fillWidth: false
        Layout.preferredWidth: 124
        spacing: 4
        RowLayout {
            spacing: 6
            Canvas {
                implicitWidth: 16
                implicitHeight: 16
                onPaint: {
                    const c = getContext("2d");
                    const line = (x1, y1, x2, y2) => { c.moveTo(x1, y1); c.lineTo(x2, y2); };
                    c.clearRect(0, 0, width, height);
                    c.strokeStyle = metric.ink;
                    c.lineWidth = 1.25;
                    c.lineCap = "round";
                    c.beginPath();
                    if (metric.channel === 0) {
                        c.rect(3.5, 3.5, 9, 9);
                        c.rect(6.5, 6.5, 3, 3);
                        for (const n of [6, 10]) {
                            line(n, 1.5, n, 3.5);
                            line(n, 12.5, n, 14.5);
                            line(1.5, n, 3.5, n);
                            line(12.5, n, 14.5, n);
                        }
                    } else if (metric.channel === 1) {
                        c.rect(1.5, 4, 13, 7.5);
                        for (const n of [4, 6.5, 9.5, 12]) {
                            line(n, 6.5, n, 9);
                            line(n, 11.5, n, 13);
                        }
                    } else {
                        c.rect(2, 3.5, 12.5, 8.5);
                        line(1.5, 2, 1.5, 14);
                        line(5, 14, 9, 14);
                        line(4, 7, 5, 7);
                        line(4, 9, 5, 9);
                        c.moveTo(12.5, 7.75);
                        c.arc(10, 7.75, 2.5, 0, Math.PI * 2);
                    }
                    c.stroke();
                }
            }
            Label { text: metric.title; font.weight: Font.DemiBold }
        }
        Label { Layout.fillWidth: true; text: metric.detail; size: 11; color: Theme.dim }
    }
    Trace {
        Layout.fillWidth: true
        implicitHeight: 33
        channel: metric.channel
        ink: metric.ink
    }
    ColumnLayout {
        Layout.fillWidth: false
        Layout.preferredWidth: 61
        spacing: 1
        Label { Layout.alignment: Qt.AlignRight; text: metric.usage; size: 16; font.weight: Font.Medium }
        Label { Layout.alignment: Qt.AlignRight; text: metric.extra; size: 11; color: Theme.dim }
    }
}
