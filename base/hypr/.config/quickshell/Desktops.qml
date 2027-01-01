import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

BarButton {
    id: root
    required property var monitor
    readonly property var all: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor === monitor).sort((a, b) => a.id - b.id)
    readonly property var current: monitor?.activeWorkspace ?? null

    // Desktops on the other screens have a number after the name.
    function title(desktop) { return desktop?.name.replace(/ \d+$/, "") ?? ""; }
    function go(desktop) {
        if (desktop) Hyprland.dispatch(`hl.dsp.focus({ workspace = ${desktop.id} })`);
        Panels.close();
    }

    name: "desktops"
    spacing: 5
    onStepped: direction => go(all[all.indexOf(current) + direction])

    Repeater {
        model: root.all
        Rectangle {
            required property var modelData
            readonly property bool selected: modelData === root.current
            implicitWidth: selected ? 15 : 6
            implicitHeight: 6
            radius: 3
            color: selected ? Theme.accent : modelData.urgent ? Theme.warn : Theme.text
            // Desktops with windows on them stand out a little more.
            opacity: selected || modelData.urgent ? 1 : modelData.toplevels.values.length ? 0.7 : 0.3
            Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }
    Label { Layout.leftMargin: 3; text: root.title(root.current) }

    panel: Component {
        RowLayout {
            spacing: 8
            Repeater {
                model: root.all
                ColumnLayout {
                    id: desk
                    required property var modelData
                    readonly property bool selected: modelData === root.current
                    spacing: 5
                    Rectangle {
                        implicitWidth: 104
                        implicitHeight: 60
                        radius: 7
                        color: press.containsMouse ? Theme.hover : Theme.raised
                        border { width: desk.selected ? 2 : 1; color: desk.selected ? Theme.accent : Theme.line }
                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Repeater {
                                model: desk.modelData.toplevels.values.slice(0, 4)
                                Icon {
                                    required property var modelData
                                    readonly property string app: modelData.wayland?.appId || modelData.lastIpcObject?.class || ""
                                    // The list of apps loads in the background, so look again once it has.
                                    readonly property bool loaded: DesktopEntries.applications.values.length > 0
                                    implicitSize: 20
                                    name: (loaded && DesktopEntries.heuristicLookup(app)?.icon) || "application-x-executable"
                                }
                            }
                        }
                        MouseArea {
                            id: press
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.go(desk.modelData)
                        }
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.title(desk.modelData)
                        size: 12
                        color: desk.selected ? Theme.text : Theme.dim
                    }
                }
            }
        }
    }
}
