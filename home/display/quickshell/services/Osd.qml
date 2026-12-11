// Osd — when to show the on-screen display, and for what: "volume", "mic" or
// "brightness". Hides itself after 1.5 s; hovering the OSD holds it open.
// Depends on: config/Theme.qml, services/[Audio, Brightness, PanelState].qml.
// Used by:    modules/popups/OsdPopup.qml; niri keybinds via IPC (brightness).
//
// Volume, mute and mic changes arrive as PipeWire events, so the existing
// `wpctl` keybinds trigger the OSD with no changes. The backlight has no
// change events, so the brightness keys call `qs ipc call osd brightness`
// after running brightnessctl.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

Singleton {
    id: root

    property string kind: "volume"
    property bool shown: false
    property bool hovered: false   // set by the OSD while the mouse is over it

    // PipeWire reports the initial volume/mute values right after startup;
    // those aren't user changes, so ignore events for the first 2 s.
    property bool armed: false

    function show(newKind: string): void {
        // A panel is open (e.g. the sound page): it already shows the value.
        if (PanelState.open)
            return;
        kind = newKind;
        shown = true;
        hideTimer.restart();
    }

    function hide(): void {
        shown = false;
    }

    // `running` is false while hovered; when the mouse leaves, it starts
    // again from zero, so the OSD stays a full 1.5 s after you let go.
    Timer {
        id: hideTimer
        interval: Theme.osdTimeout
        running: root.shown && !root.hovered
        onTriggered: root.shown = false
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }

    // React to every volume / mute / mic change, whoever made it (keys,
    // another app, the OSD's own slider).
    Connections {
        target: Audio
        function onVolumeChanged() {
            if (root.armed)
                root.show("volume");
        }
        function onMutedChanged() {
            if (root.armed)
                root.show("volume");
        }
        function onMicMutedChanged() {
            if (root.armed)
                root.show("mic");
        }
    }

    // From a terminal or a niri keybind:
    //   qs ipc call osd brightness      (re-reads the backlight, then shows it)
    //   qs ipc call osd trigger volume  (or mic; not "show": qs reserves that word)
    IpcHandler {
        target: "osd"

        function brightness(): void {
            Brightness.refresh();
            root.show("brightness");
        }
        function trigger(kind: string): void {
            root.show(kind);
        }
    }
}
