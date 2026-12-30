pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    id: root
    preferredRepresentation: compactRepresentation
    Mpris.Mpris2Model { id: players }
    readonly property var player: players.currentPlayer
    readonly property bool playing: player?.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool paused: player?.playbackStatus === Mpris.PlaybackStatus.Paused
    readonly property bool shown: playing || (paused && (grace.running || expanded))
    readonly property string titleText: player?.track || player?.identity || "Now playing"
    readonly property string artistText: player?.artist || player?.identity || ""
    readonly property real duration: player?.length ?? 0
    readonly property real position: player?.position ?? 0
    Plasmoid.status: shown ? PlasmaCore.Types.ActiveStatus : PlasmaCore.Types.HiddenStatus
    toolTipMainText: titleText
    toolTipSubText: artistText
    Timer { id: grace; interval: 15000 }
    onPlayingChanged: {
        if (playing) grace.stop()
        else if (player?.playbackStatus === Mpris.PlaybackStatus.Paused) grace.restart()
    }
    onShownChanged: if (!shown) expanded = false
    Timer {
        running: root.expanded && root.playing && root.duration > 0
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player?.updatePosition()
    }
    function timeLabel(us) {
        const s = Math.max(0, Math.floor(us / 1000000))
        return Math.floor(s/60) + ":" + String(s%60).padStart(2,"0")
    }
    compactRepresentation: MouseArea {
        id: toggle
        readonly property int panelWidth: root.shown ? Math.min(254, text.implicitWidth + 41) : 0
        Layout.minimumWidth: panelWidth
        Layout.preferredWidth: panelWidth
        Layout.maximumWidth: panelWidth
        visible: root.shown
        clip: true
        activeFocusOnTab: root.shown
        Accessible.name: root.titleText
        Accessible.role: Accessible.Button
        Keys.onReturnPressed: root.expanded = !root.expanded
        Keys.onSpacePressed: root.expanded = !root.expanded
        property bool wasOpen
        onPressed: wasOpen = root.expanded
        onClicked: root.expanded = !wasOpen
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 7
            visible: root.shown
            Row {
                spacing: 2
                Repeater {
                    model: root.playing ? [6,13,9,15,7] : [12,12]
                    Rectangle {
                        required property int modelData
                        width: root.playing ? 2 : 4
                        height: modelData
                        y: (16-height)/2
                        color: Kirigami.Theme.focusColor
                        radius: 1
                    }
                }
            }
            PC.Label {
                id: text
                Layout.fillWidth: true
                text: root.titleText
                textFormat: Text.PlainText
                elide: Text.ElideRight
            }
        }
    }
    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: 280
        Layout.preferredWidth: 324
        Layout.minimumHeight: 122
        Layout.preferredHeight: 130
        spacing: 6
        RowLayout {
            spacing: 13
            Item {
                Layout.preferredWidth: 80
                Layout.preferredHeight: 80
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 42; height: 42
                    source: root.player?.iconName || "audio-x-generic"
                    visible: art.status !== Image.Ready
                }
                Image {
                    id: art
                    anchors.fill: parent
                    source: root.expanded ? (root.player?.artUrl ?? "") : ""
                    sourceSize: Qt.size(160,160)
                    asynchronous: true
                    fillMode: Image.PreserveAspectFit
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                PC.Label {
                    Layout.fillWidth: true
                    font.bold: true
                    text: root.titleText
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
                PC.Label {
                    Layout.fillWidth: true
                    text: root.artistText
                    textFormat: Text.PlainText
                    opacity: 0.75
                    elide: Text.ElideRight
                }
                RowLayout {
                    spacing: 6
                    PC.ToolButton {
                        icon.name: "media-skip-backward"
                        Accessible.name: "Previous track"
                        enabled: root.player?.canGoPrevious ?? false
                        onClicked: root.player.Previous()
                    }
                    PC.ToolButton {
                        icon.name: root.playing ? "media-playback-pause" : "media-playback-start"
                        Accessible.name: root.playing ? "Pause" : "Play"
                        enabled: (root.playing ? root.player?.canPause : root.player?.canPlay) ?? false
                        onClicked: root.player.PlayPause()
                    }
                    PC.ToolButton {
                        icon.name: "media-skip-forward"
                        Accessible.name: "Next track"
                        enabled: root.player?.canGoNext ?? false
                        onClicked: root.player.Next()
                    }
                }
            }
        }
        RowLayout {
            visible: root.duration > 0
            PC.Label { text: root.timeLabel(seek.value); opacity: 0.8 }
            PC.Slider {
                id: seek
                Layout.fillWidth: true
                Accessible.name: "Playback position"
                enabled: root.player?.canSeek ?? false
                from: 0
                to: Math.max(1, root.duration)
                live: false
                value: root.position
                onMoved: if (root.player?.canSeek) root.player.position = value
            }
            PC.Label { text: root.timeLabel(root.duration); opacity: 0.8 }
        }
    }
}
