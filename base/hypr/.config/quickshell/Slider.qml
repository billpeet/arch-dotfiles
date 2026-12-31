import QtQuick

// A slider from 0 to 1. It reports moves and leaves changing `value` to the owner.
Item {
    id: root
    property real value: 0
    signal moved(real value)
    readonly property real shown: Math.max(0, Math.min(1, value))
    implicitHeight: 22
    implicitWidth: 160

    Rectangle {
        id: track
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 5
        radius: 3
        color: Theme.hover
        Rectangle {
            width: knob.x + knob.width / 2
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }
    Rectangle {
        id: knob
        x: root.shown * (root.width - width)
        anchors.verticalCenter: parent.verticalCenter
        width: 14; height: 14; radius: 7
        color: Theme.text
    }
    MouseArea {
        anchors.fill: parent
        preventStealing: true
        function move(x) { root.moved(Math.max(0, Math.min(1, (x - knob.width / 2) / (root.width - knob.width)))); }
        onPressed: mouse => move(mouse.x)
        onPositionChanged: mouse => move(mouse.x)
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + wheel.angleDelta.y / 2400)))
    }
}
