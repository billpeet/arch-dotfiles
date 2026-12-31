import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

// One notification, as a pop-up or in the list. A click opens it; a right-click dismisses it.
Rectangle {
    id: card
    required property var notice
    property string age
    readonly property bool urgent: notice.urgency === NotificationUrgency.Critical
    readonly property alias hovered: hover.hovered
    readonly property string picture: {
        const source = notice.image || notice.appIcon;
        if (!source) return "";
        return /^(\/|[a-z]+:)/.test(source) ? source.replace(/^\//, "file:///") : Quickshell.iconPath(source, true);
    }
    // The default action was used, so whatever is showing this can close.
    signal opened

    implicitHeight: content.implicitHeight + 24
    radius: Theme.radius

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            const main = card.notice.actions.find(a => a.identifier === "default");
            if (mouse.button === Qt.RightButton || !main) return card.notice.dismiss();
            card.opened();
            main.invoke();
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

            RowLayout {
                visible: card.notice.appName !== "" || card.age !== ""
                Label { Layout.fillWidth: true; text: card.notice.appName; color: Theme.dim; size: 11 }
                Label { text: card.age; color: Theme.dim; size: 11 }
            }
            Label {
                Layout.fillWidth: true
                text: card.notice.summary
                wrapMode: Text.Wrap
                maximumLineCount: 2
                size: 14
                font.weight: Font.DemiBold
            }
            Label {
                visible: text !== ""
                Layout.fillWidth: true
                text: card.notice.body
                textFormat: Text.StyledText
                color: Theme.dim
                linkColor: Theme.accent
                wrapMode: Text.Wrap
                maximumLineCount: 4
                onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
            }
            Flow {
                visible: buttons.count > 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 6
                Repeater {
                    id: buttons
                    model: card.notice.actions.filter(a => a.identifier !== "default")
                    Chip {
                        required property var modelData
                        text: modelData.text
                        onClicked: modelData.invoke()
                    }
                }
            }
        }
    }
}
