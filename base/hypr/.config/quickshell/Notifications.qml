// Pop-up notifications at the top right.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

PanelWindow {
    id: window
    readonly property int shown: 5

    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    visible: server.trackedNotifications.values.length > 0
    implicitWidth: 380
    implicitHeight: Math.max(1, list.implicitHeight)
    color: "transparent"

    NotificationServer {
        id: server
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        onNotification: notification => {
            // A newer message with the same tag replaces the older one.
            const tag = notification.hints["x-canonical-private-synchronous"];
            if (tag) {
                for (const old of [...trackedNotifications.values])
                    if (old.hints["x-canonical-private-synchronous"] === tag) old.dismiss();
            }
            notification.tracked = true;
        }
    }

    ColumnLayout {
        id: list
        width: parent.width
        spacing: 8

        Repeater {
            model: server.trackedNotifications

            Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool urgent: modelData.urgency === NotificationUrgency.Critical
                readonly property string picture: {
                    const source = modelData.image || modelData.appIcon;
                    if (!source) return "";
                    return /^(\/|[a-z]+:)/.test(source) ? source.replace(/^\//, "file:///") : Quickshell.iconPath(source, true);
                }

                visible: index < window.shown
                Layout.fillWidth: true
                implicitHeight: content.implicitHeight + 24
                radius: Theme.radius
                color: Theme.base
                border { width: 1; color: urgent ? Theme.bad : Theme.line }

                HoverHandler { id: hover }

                // Urgent ones stay until they are dismissed. An app can also ask for no limit (0).
                // The timeout is in milliseconds, although Quickshell 0.3 documents seconds.
                Timer {
                    running: card.visible && !card.urgent && !hover.hovered && card.modelData.expireTimeout !== 0
                    interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 5000
                    onTriggered: card.modelData.expire()
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        const main = card.modelData.actions.find(a => a.identifier === "default");
                        if (main && mouse.button === Qt.LeftButton) main.invoke();
                        else card.modelData.dismiss();
                    }
                }

                RowLayout {
                    id: content
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 12

                    Image {
                        visible: card.picture !== "" && status !== Image.Error
                        source: card.picture
                        sourceSize { width: 80; height: 80 }
                        fillMode: Image.PreserveAspectFit
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        Layout.alignment: Qt.AlignTop
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        Text {
                            visible: text !== ""
                            text: card.modelData.appName
                            color: Theme.dim
                            font { family: Theme.font; pixelSize: 11 }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: card.modelData.summary
                            textFormat: Text.PlainText
                            color: Theme.text
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                        }
                        Text {
                            visible: text !== ""
                            Layout.fillWidth: true
                            text: card.modelData.body
                            textFormat: Text.StyledText
                            color: Theme.dim
                            linkColor: Theme.accent
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            font { family: Theme.font; pixelSize: 13 }
                            onLinkActivated: link => Qt.openUrlExternally(link)
                        }
                        Flow {
                            visible: buttons.count > 0
                            Layout.fillWidth: true
                            Layout.topMargin: 4
                            spacing: 6

                            Repeater {
                                id: buttons
                                model: card.modelData.actions.filter(a => a.identifier !== "default")

                                Rectangle {
                                    id: button
                                    required property var modelData
                                    implicitWidth: label.implicitWidth + 20
                                    implicitHeight: 26
                                    radius: 6
                                    color: press.containsMouse ? "#33ffffff" : "#1affffff"
                                    Text {
                                        id: label
                                        anchors.centerIn: parent
                                        text: button.modelData.text
                                        color: Theme.text
                                        font { family: Theme.font; pixelSize: 12 }
                                    }
                                    MouseArea {
                                        id: press
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: button.modelData.invoke()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
