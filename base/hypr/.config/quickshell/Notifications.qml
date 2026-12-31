// Pop-up notifications at the top right.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    readonly property int most: 5

    anchors { top: true; right: true }
    margins { top: 6; right: 6 }
    exclusiveZone: 0
    WlrLayershell.namespace: "notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    visible: Inbox.popups.length > 0
    implicitWidth: 380
    implicitHeight: Math.max(1, list.implicitHeight)
    color: "transparent"

    ColumnLayout {
        id: list
        width: parent.width
        spacing: 8

        Repeater {
            model: ScriptModel { values: Inbox.popups.slice(0, window.most) }

            NoticeCard {
                id: card
                required property var modelData
                notice: modelData
                Layout.fillWidth: true
                color: Theme.base
                border { width: 1; color: urgent ? Theme.bad : Theme.line }

                // Urgent ones stay until they are dismissed. An app can also ask for no limit (0).
                // The timeout is in milliseconds, although Quickshell 0.3 documents seconds.
                Timer {
                    id: timeout
                    running: !card.urgent && !card.hovered && card.notice.expireTimeout !== 0
                    interval: card.notice.expireTimeout > 0 ? card.notice.expireTimeout : 5000
                    onTriggered: Inbox.timedOut(card.notice)
                }
                Connections {
                    target: card.notice
                    function onBodyChanged() { if (timeout.running) timeout.restart(); }
                }
            }
        }
    }
}
