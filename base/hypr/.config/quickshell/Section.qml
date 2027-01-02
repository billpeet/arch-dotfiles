import QtQuick
import QtQuick.Layouts

// A section of the system monitor. A click shows or hides the processes using the most.
ColumnLayout {
    id: section
    required property string kind
    default property alias content: head.data
    readonly property bool expanded: Stats.expanded.includes(kind)
    spacing: 6
    MouseArea {
        id: over
        Layout.fillWidth: true
        implicitHeight: head.implicitHeight
        hoverEnabled: true
        onClicked: Stats.expand(section.kind)
        Rectangle {
            anchors { fill: parent; margins: -5 }
            radius: 7
            color: over.containsMouse ? Theme.raised : "transparent"
        }
        RowLayout {
            anchors.fill: parent
            spacing: 8
            ColumnLayout { id: head; Layout.fillWidth: true; spacing: 10 }
            Icon { name: "pan-down-symbolic"; implicitSize: 12; color: Theme.dim; rotation: section.expanded ? 180 : 0 }
        }
    }
    Loader {
        Layout.fillWidth: true
        active: section.expanded
        visible: active
        sourceComponent: Processes { kind: section.kind }
    }
}
