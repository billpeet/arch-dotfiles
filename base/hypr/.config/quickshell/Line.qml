import QtQuick
import QtQuick.Layouts

// A line in a list or menu.
Rectangle {
    id: line
    property string icon
    property string title
    property string note
    property bool on: false
    readonly property real natural: row.implicitWidth + 20
    signal clicked
    Layout.fillWidth: true
    implicitHeight: 32
    radius: 7
    color: over.containsMouse ? Theme.raised : "transparent"
    RowLayout {
        id: row
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        spacing: 10
        Icon { visible: line.icon; name: line.icon; color: line.on ? Theme.accent : Theme.text }
        Label { Layout.fillWidth: true; text: line.title; color: line.on ? Theme.accent : Theme.text }
        Label { visible: text; text: line.note; color: Theme.dim; size: 11 }
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: line.clicked() }
}
