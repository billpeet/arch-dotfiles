import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Pinned and open apps along the bottom. Drag a pinned one to move it.
// It stays out of sight until the pointer touches the bottom edge of the screen.
PanelWindow {
    id: dock
    required property var modelData
    readonly property var apps: Apps.all
    readonly property int pins: Apps.pinned.length
    readonly property int pad: 8
    readonly property int split: pins > 0 && apps.length > pins ? 13 : 0
    // Shrinks if there are too many to fit.
    readonly property real slot: Math.min(52, (width - 40 - pad * 2 - split) / Math.max(1, apps.length))
    readonly property int over: mouse.containsMouse ? at(mouse.mouseX) : -1
    readonly property bool menuOpen: Panels.open === "dock" && Panels.screen === screen
    readonly property bool wanted: edgeHover.hovered || bodyHover.hovered || menuOpen || dragged !== ""
    property bool shown: false
    property string chosen
    property string dragged

    function place(index) { return pad + index * slot + (index >= pins ? split : 0); }
    function at(x) { return apps.findIndex((id, i) => x >= place(i) && x < place(i) + slot); }

    screen: modelData
    anchors { bottom: true; left: true; right: true }
    implicitHeight: Theme.dock + 56
    exclusiveZone: 0
    WlrLayershell.namespace: "dock"
    color: "transparent"
    mask: Region {
        item: edge
        Region { item: body }
    }
    onWantedChanged: {
        if (wanted) shown = true;
        else leave.restart();
    }
    Timer { id: leave; interval: 400; onTriggered: dock.shown = dock.wanted }

    Item {
        id: edge
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 2
        HoverHandler { id: edgeHover }
    }
    // The dock and the gap below it.
    Item {
        id: body
        anchors { bottom: parent.bottom; bottomMargin: dock.shown ? 0 : -height; horizontalCenter: parent.horizontalCenter }
        width: pill.width
        height: Theme.dock + 6
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        HoverHandler { id: bodyHover }

        Rectangle {
            id: pill
            visible: dock.apps.length > 0
            width: dock.place(dock.apps.length) + dock.pad
            height: Theme.dock
            radius: 16
            color: Theme.base
            border { width: 1; color: Theme.line }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            Rectangle {
                visible: dock.split > 0
                x: dock.pad + dock.pins * dock.slot + 6
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 32
                color: Theme.line
            }

            Repeater {
                model: ScriptModel { values: dock.apps }
                Item {
                    id: app
                    required property string modelData
                    required property int index
                    readonly property var windows: Apps.windows[modelData] ?? []
                    readonly property bool active: windows.includes(Hyprland.activeToplevel)
                    readonly property bool urgent: windows.some(w => w.urgent)
                    readonly property bool held: dock.dragged === modelData
                    // Icons grow as the pointer nears them.
                    readonly property real reach: Math.abs(mouse.mouseX - dock.place(index) - dock.slot / 2) / dock.slot
                    readonly property real grown: 1 + 0.25 * mouse.strength * Math.exp(-1.2 * reach * reach)
                    property bool ready: false

                    x: held ? mouse.mouseX - width / 2 : dock.place(index)
                    z: held ? 1 : 0
                    width: dock.slot
                    height: parent.height
                    Component.onCompleted: ready = true
                    Behavior on x {
                        enabled: app.ready && !app.held
                        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                    }

                    Icon {
                        id: icon
                        // Drawn at its largest size, so it stays sharp.
                        implicitSize: (dock.slot - 8) * 1.25
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 + hop }
                        property real hop: 0
                        transformOrigin: Item.Bottom
                        scale: app.grown / 1.25
                        mipmap: true
                        name: Apps.entry(app.modelData)?.icon || "application-x-executable"
                        opacity: mouse.pressed && dock.apps[dock.over] === app.modelData ? 0.7 : 1
                        SequentialAnimation on hop {
                            running: app.modelData in Apps.starting
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            NumberAnimation { to: 14; duration: 260; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 0; duration: 260; easing.type: Easing.InQuad }
                            PauseAnimation { duration: 120 }
                        }
                    }
                    // A dot for each window, up to three.
                    Row {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
                        spacing: 3
                        Repeater {
                            model: Math.min(3, app.windows.length)
                            Rectangle {
                                width: 4
                                height: 4
                                radius: 2
                                color: app.active ? Theme.accent : app.urgent ? Theme.warn : Theme.dim
                            }
                        }
                    }
                }
            }

            MouseArea {
                id: mouse
                property real strength: containsMouse && !dock.menuOpen && !dock.dragged ? 1 : 0
                property real from: 0
                property string target
                property bool again
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                Behavior on strength { NumberAnimation { duration: 120 } }

                onPressed: event => {
                    from = event.x;
                    target = dock.apps[dock.at(event.x)] ?? "";
                    again = dock.menuOpen && dock.chosen === target;
                    Panels.close();
                }
                onPositionChanged: event => {
                    if (!dock.dragged) {
                        if (!(event.buttons & Qt.LeftButton) || Math.abs(event.x - from) < 8 || !Apps.pinned.includes(target)) return;
                        dock.dragged = target;
                    }
                    const other = Apps.pinned[Math.max(0, Math.min(dock.pins - 1, Math.floor((event.x - dock.pad) / dock.slot)))];
                    if (other !== dock.dragged) Apps.move(dock.dragged, other);
                }
                onReleased: event => {
                    if (dock.dragged) {
                        dock.dragged = "";
                        return Apps.save();
                    }
                    if (!target || !containsMouse || dock.apps[dock.at(event.x)] !== target) return;
                    if (event.button === Qt.LeftButton) Apps.activate(target);
                    else if (event.button === Qt.MiddleButton) Apps.launch(target);
                    else if (!again) {
                        dock.chosen = target;
                        Panels.toggle("dock", dock.screen);
                    }
                }
                onCanceled: dock.dragged = ""
            }
            // What the menu points at.
            Item {
                id: spot
                readonly property string name: "dock"
                readonly property var window: dock
                readonly property Component panel: Component { DockMenu { app: dock.chosen } }
                x: dock.place(dock.apps.indexOf(dock.chosen))
                width: dock.slot
            }
        }
    }

    Rectangle {
        visible: dock.over >= 0 && !dock.menuOpen && !dock.dragged
        x: body.x + dock.place(dock.over) + (dock.slot - width) / 2
        anchors { bottom: body.top; bottomMargin: 10 }
        width: name.implicitWidth + 20
        height: 26
        radius: 8
        color: Theme.base
        border { width: 1; color: Theme.line }
        Label { id: name; anchors.centerIn: parent; text: Apps.title(dock.apps[dock.over] ?? ""); size: 12 }
    }

    LazyLoader {
        active: dock.menuOpen
        Popup { button: spot; above: true }
    }
}
