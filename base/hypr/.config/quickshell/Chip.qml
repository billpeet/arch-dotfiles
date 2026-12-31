import QtQuick
import QtQuick.Layouts

// A button inside a panel: an icon, some text, or both.
Rectangle {
    id: root
    property string icon
    property string text
    property bool checked: false
    property bool flat: false
    readonly property color ink: checked ? Theme.inkOnAccent : Theme.text
    signal clicked

    implicitWidth: row.implicitWidth + (text ? 20 : 12)
    implicitHeight: 28
    radius: 7
    opacity: enabled ? 1 : 0.4
    color: checked ? Theme.accent : mouse.containsMouse ? Theme.hover : flat ? "transparent" : Theme.raised

    RowLayout {
        id: row
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 12)
        spacing: 6
        Icon { visible: root.icon; name: root.icon; color: root.ink }
        Label { visible: root.text; text: root.text; color: root.ink; size: 12; Layout.fillWidth: true }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
