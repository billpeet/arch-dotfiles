pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? true
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? true
    readonly property string icon: `audio-volume-${muted || volume === 0 ? "muted" : volume < 0.34 ? "low" : volume < 0.67 ? "medium" : "high"}-symbolic`
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    // Built-in devices have a very long description, and a short nickname.
    function label(node) { return node.description.length > 32 && node.nickname ? node.nickname : node.description; }

    PwObjectTracker { objects: [root.sink, root.source].filter(Boolean) }
}
