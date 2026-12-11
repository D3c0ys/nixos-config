// Audio — volume and mute of the default output (speakers/headphones), mute of
// the default input (microphone), and choosing which devices are the defaults,
// via PipeWire.
// Depends on: PipeWire (already running on this system).
// Used by:    modules/bar/StatusIcons.qml, modules/panel/DeviceStatus.qml,
//             modules/panel/AudioPage.qml, services/Osd.qml, modules/popups/OsdPopup.qml.
//
// PipeWire pushes changes (including from the volume/mic keys), so nothing polls.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // The current default output/input. Bindings: they follow you when you
    // switch devices (e.g. plug in headphones or pick another microphone).
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property bool available: sink !== null && sink.audio !== null
    readonly property real volume: sink?.audio?.volume ?? 0     // 0–1
    readonly property bool muted: sink?.audio?.muted ?? false

    readonly property bool micAvailable: source !== null && source.audio !== null
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property string micName: deviceName(source)

    // Every real device (not app streams), for the device pickers. `type` is a
    // set of flags; `& PwNodeType.Audio` keeps audio devices and drops video.
    // (PipeWire only fills `nodes` once something tracks a node, which the
    // PwObjectTracker below does.)
    readonly property var outputs: Pipewire.nodes.values.filter(n => !n.isStream && n.isSink && (n.type & PwNodeType.Audio))
    readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isStream && !n.isSink && (n.type & PwNodeType.Audio))

    function deviceName(node: var): string {
        return node ? (node.description || node.nickname || node.name) : "";
    }

    // Make `node` the default output/input. PipeWire moves playing audio over,
    // and `sink` / `source` above follow automatically.
    function setOutput(node: var): void {
        Pipewire.preferredDefaultAudioSink = node;
    }
    function setInput(node: var): void {
        Pipewire.preferredDefaultAudioSource = node;
    }

    function setVolume(value: real): void {
        if (available)
            sink.audio.volume = Math.max(0, Math.min(1, value));
    }

    function toggleMute(): void {
        if (available)
            sink.audio.muted = !sink.audio.muted;
    }

    function toggleMic(): void {
        if (micAvailable)
            source.audio.muted = !source.audio.muted;
    }

    // PipeWire only sends live volume/mute updates for nodes that something is
    // "tracking". Without this, `volume`, `muted` and `micMuted` would never change.
    PwObjectTracker {
        objects: [root.sink, root.source]
    }
}
