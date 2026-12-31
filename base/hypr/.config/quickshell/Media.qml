import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris

// What is playing. It leaves the bar 15 seconds after a pause.
BarButton {
    id: root
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld"))
    property var last: null
    readonly property var player: players.find(p => p.isPlaying) ?? (players.includes(last) ? last : null)
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string track: player?.trackTitle || player?.identity || ""
    readonly property string artist: player?.trackArtist || player?.identity || ""

    function time(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    name: "media"
    visible: playing || (player !== null && (grace.running || open))
    spacing: 7
    onPlayingChanged: {
        if (playing) { last = player; grace.stop(); }
        else grace.restart();
    }
    onPlayerChanged: if (playing) last = player
    onVisibleChanged: if (!visible && open) Panels.close()
    Timer { id: grace; interval: 15000 }

    Row {
        spacing: 2
        Repeater {
            model: root.playing ? [6, 13, 9, 15, 7] : [12, 12]
            Rectangle {
                required property int modelData
                y: (16 - height) / 2
                width: root.playing ? 2 : 4
                height: modelData
                radius: 1
                color: Theme.accent
            }
        }
    }
    Label { text: root.track; Layout.maximumWidth: 240 }

    panel: Component {
        ColumnLayout {
            spacing: 10
            // The player only reports its position when asked.
            Timer {
                running: root.playing
                interval: 1000
                repeat: true
                triggeredOnStart: true
                onTriggered: root.player?.positionChanged()
            }
            RowLayout {
                spacing: 13
                Rectangle {
                    implicitWidth: 80
                    implicitHeight: 80
                    radius: 7
                    color: Theme.raised
                    clip: true
                    Icon { anchors.centerIn: parent; implicitSize: 36; name: "audio-x-generic"; visible: art.status !== Image.Ready }
                    Image {
                        id: art
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        sourceSize: Qt.size(160, 160)
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                    }
                }
                ColumnLayout {
                    spacing: 3
                    Label { Layout.preferredWidth: 220; text: root.track; font.weight: Font.DemiBold }
                    Label { Layout.preferredWidth: 220; text: root.artist; color: Theme.dim }
                    RowLayout {
                        spacing: 4
                        Chip { flat: true; icon: "media-skip-backward-symbolic"; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
                        Chip {
                            icon: root.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"
                            enabled: root.player?.canTogglePlaying ?? false
                            onClicked: root.player.togglePlaying()
                        }
                        Chip { flat: true; icon: "media-skip-forward-symbolic"; enabled: root.player?.canGoNext ?? false; onClicked: root.player.next() }
                    }
                }
            }
            RowLayout {
                visible: (root.player?.lengthSupported ?? false) && root.player.length > 0
                spacing: 8
                Label { text: root.time(root.player?.position ?? 0); size: 11; color: Theme.dim }
                Slider {
                    Layout.fillWidth: true
                    enabled: root.player?.canSeek ?? false
                    value: root.player ? root.player.position / Math.max(1, root.player.length) : 0
                    onMoved: value => root.player.position = value * root.player.length
                }
                Label { text: root.time(root.player?.length ?? 0); size: 11; color: Theme.dim }
            }
        }
    }
}
