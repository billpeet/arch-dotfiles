pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as Tasks
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Tasks.VirtualDesktopInfo { id: desktops }
    Tasks.ActivityInfo { id: activities }
    readonly property int selected: desktops.desktopIds.indexOf(desktops.currentDesktop)
    readonly property string currentName: desktops.desktopNames[selected] || "Workspaces"
    toolTipMainText: currentName
    toolTipSubText: "Choose a desktop or scroll to switch · Meta+G for Grid View"
    function activate(n) {
        if (n < 0 || n >= desktops.numberOfDesktops) return
        if (n !== selected) {
            DBus.SessionBus.asyncCall({service:"org.kde.KWin", path:"/KWin",
                iface:"org.kde.KWin", member:"setCurrentDesktop",
                signature:"(i)", arguments:[new DBus.int32(n+1)]})
        }
        expanded = false
    }
    compactRepresentation: MouseArea {
        id: button
        readonly property real panelWidth: content.implicitWidth + 12
        Layout.minimumWidth: panelWidth
        Layout.preferredWidth: panelWidth
        Layout.maximumWidth: panelWidth
        activeFocusOnTab: true
        Accessible.name: root.currentName
        Accessible.role: Accessible.Button
        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded
        property bool wasOpen
        onPressed: wasOpen = root.expanded
        onClicked: root.expanded = !wasOpen
        onWheel: wheel => {
            if (wheel.angleDelta.y) root.activate(root.selected + (wheel.angleDelta.y > 0 ? -1 : 1))
        }
        RowLayout {
            id: content
            anchors.centerIn: parent
            spacing: 5
            Repeater {
                model: desktops.numberOfDesktops
                Rectangle {
                    required property int index
                    implicitWidth: index === root.selected ? 15 : 6
                    implicitHeight: 6
                    radius: 3
                    color: index === root.selected ? Kirigami.Theme.focusColor : Kirigami.Theme.textColor
                    opacity: index === root.selected ? 1 : 0.54
                }
            }
            PC.Label { Layout.leftMargin: 3; text: root.currentName; textFormat: Text.PlainText }
        }
    }
    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: 418
        Layout.preferredHeight: 126
        Layout.minimumWidth: 340
        Layout.minimumHeight: 118
        spacing: 7
        RowLayout {
            Layout.fillWidth: true
            PC.Label { text: "Virtual desktops"; font.bold: true; Layout.fillWidth: true }
            PC.Label { text: "Meta + G"; opacity: 0.7 }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: desktops.desktopIds
                PC.Button {
                    id: desk
                    required property int index
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 94
                    Layout.minimumWidth: 65
                    Layout.fillHeight: true
                    checked: root.selected === index
                    Accessible.name: desktops.desktopNames[index] ?? ""
                    onClicked: root.activate(index)
                    contentItem: ColumnLayout {
                        spacing: 4
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 35
                            color: "#242932"
                            border.color: desk.checked ? Kirigami.Theme.focusColor : "#50545b"
                            radius: 5
                            Row {
                                anchors.centerIn: parent
                                spacing: 2
                                Repeater {
                                    model: Tasks.TasksModel {
                                        filterByVirtualDesktop: true
                                        virtualDesktop: desk.modelData
                                        filterByActivity: true
                                        activity: activities.currentActivity
                                        groupMode: Tasks.TasksModel.GroupDisabled
                                    }
                                    Kirigami.Icon {
                                        required property int index
                                        required property var model
                                        visible: index < 3
                                        width: 18; height: 18
                                        source: model.decoration
                                    }
                                }
                            }
                        }
                        PC.Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: desktops.desktopNames[desk.index] ?? ""
                            textFormat: Text.PlainText
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }
                    }
                }
            }
        }
    }
}
