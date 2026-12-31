import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

RowLayout {
    spacing: 0
    Repeater {
        model: SystemTray.items
        BarButton {
            id: item
            required property var modelData
            visible: modelData.status !== Status.Passive
            implicitWidth: 26
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mouse => {
                Panels.close();
                if (mouse.button === Qt.MiddleButton) modelData.secondaryActivate();
                else if (mouse.button === Qt.LeftButton && !modelData.onlyMenu) modelData.activate();
                else if (modelData.hasMenu) menu.open();
            }
            onStepped: direction => modelData.scroll(-direction * 120, false)
            QsMenuAnchor {
                id: menu
                menu: item.modelData.menu
                anchor {
                    item: item
                    edges: Edges.Bottom
                    gravity: Edges.Bottom
                    adjustment: PopupAdjustment.Slide
                }
            }
            Image {
                source: item.modelData.icon
                sourceSize: Qt.size(32, 32)
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
            }
        }
    }
}
