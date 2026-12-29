pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC

RowLayout {
    id: metric
    required property int channel
    required property var history
    required property string title
    required property string detail
    required property string usage
    required property string extra
    required property color ink
    spacing: 11
    Layout.fillWidth: true
    Layout.preferredHeight: 57
    Layout.fillHeight: true
    ColumnLayout {
        Layout.preferredWidth: 124
        Layout.maximumWidth: 124
        Layout.minimumWidth: 110
        spacing: 4
        RowLayout {
            spacing: 6
            Canvas {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                onPaint: {
                    const c=getContext("2d")
                    c.clearRect(0,0,width,height)
                    c.strokeStyle=metric.ink
                    c.lineWidth=1.25
                    c.lineCap="round"
                    c.beginPath()
                    if (metric.channel===0) {
                        c.rect(3.5,3.5,9,9); c.rect(6.5,6.5,3,3)
                        for (const n of [6,10]) {
                            c.moveTo(n,1.5);c.lineTo(n,3.5);c.moveTo(n,12.5);c.lineTo(n,14.5)
                            c.moveTo(1.5,n);c.lineTo(3.5,n);c.moveTo(12.5,n);c.lineTo(14.5,n)
                        }
                    } else if (metric.channel===1) {
                        c.rect(1.5,4,13,7.5)
                        for(const n of [4,6.5,9.5,12]) {
                            c.moveTo(n,6.5); c.lineTo(n,9);c.moveTo(n,11.5);c.lineTo(n,13)
                        }
                    } else {
                        c.rect(2,3.5,12.5,8.5)
                        c.moveTo(1.5,2);c.lineTo(1.5,14)
                        c.moveTo(5,14);c.lineTo(9,14)
                        c.moveTo(4,7);c.lineTo(5,7);c.moveTo(4,9);c.lineTo(5,9)
                        c.moveTo(12.5,7.75);c.arc(10,7.75,2.5,0,Math.PI*2)
                    }
                    c.stroke()
                }
            }
            PC.Label { text: metric.title; font.weight: Font.DemiBold; font.pixelSize: 13 }
        }
        PC.Label {
            Layout.fillWidth: true
            text: metric.detail
            font.pixelSize: 11
            opacity: 0.76
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }
    Trace {
        Layout.preferredHeight: 33
        Layout.fillWidth: true
        Layout.minimumWidth: 54
        samples: metric.history
        channel: metric.channel
        ink: metric.ink
    }
    ColumnLayout {
        Layout.preferredWidth: 61
        Layout.maximumWidth: 61
        spacing: 1
        PC.Label { Layout.alignment: Qt.AlignRight; text: metric.usage; font.pixelSize: 16; font.weight: Font.Medium }
        PC.Label { Layout.alignment: Qt.AlignRight; text: metric.extra; opacity: 0.76; font.pixelSize: 11 }
    }
}
