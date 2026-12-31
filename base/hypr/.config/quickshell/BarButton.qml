import QtQuick
import QtQuick.Layouts
import Quickshell

// One item in the bar. With `panel` set, a click opens that panel below it.
MouseArea {
    id: root
    default property alias content: row.data
    property string name
    property Component panel
    property alias spacing: row.spacing
    readonly property var window: QsWindow.window
    readonly property bool open: panel !== null && window !== null && Panels.open === name && Panels.screen === window.screen
    // One notch of a wheel, or the same distance on a touchpad: -1 up, 1 down.
    signal stepped(int direction)

    property real travel: 0
    implicitWidth: row.implicitWidth + 14
    implicitHeight: Theme.bar
    hoverEnabled: true
    onClicked: mouse => { if (panel && mouse.button === Qt.LeftButton) Panels.toggle(name, window.screen); }
    onWheel: wheel => {
        travel += wheel.angleDelta.y;
        if (Math.abs(travel) < 120) return;
        stepped(travel > 0 ? -1 : 1);
        travel = 0;
    }

    Rectangle {
        anchors { fill: parent; topMargin: 3; bottomMargin: 3 }
        radius: 6
        color: root.open ? Theme.hover : root.containsMouse ? Theme.raised : "transparent"
    }
    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }
    LazyLoader {
        active: root.open
        Popup { button: root }
    }
}
