// Brightness — the screen backlight, via `brightnessctl`.
// Depends on: brightnessctl (in home.packages), services/PanelState.qml.
// Used by:    modules/panel/DeviceStatus.qml, services/Osd.qml, modules/popups/OsdPopup.qml.
//
// The kernel offers no change events for the backlight, so this has to poll,
// but only while the panel is open (nothing shows brightness otherwise) and
// only every 5 s. Opening the panel reads it immediately.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: root

    property bool available: false
    property real level: 0          // 0–1

    // Ask brightnessctl to set a level (0–1). Never fully 0: that turns the
    // panel off on many laptops. If a previous `set` is still running, only
    // the latest value is remembered and applied when it finishes, so dragging
    // the slider doesn't pile up dozens of processes.
    property real pending: -1

    // Read the current level now (used by the OSD after a brightness key).
    function refresh(): void {
        reader.running = true;
    }

    function set(value: real): void {
        level = Math.max(0.01, Math.min(1, value));   // update the UI right away
        if (writer.running) {
            pending = level;
            return;
        }
        writer.apply(level);
    }

    // Read: "intel_backlight,backlight,125,25%,504" → current 125 of max 504.
    Process {
        id: reader
        command: ["brightnessctl", "--class=backlight", "-m"]
        // StdioCollector gathers all of stdout; `streamFinished` fires once
        // the process has written everything.
        stdout: StdioCollector {
            onStreamFinished: {
                const fields = text.trim().split(",");
                const current = parseInt(fields[2]);
                const max = parseInt(fields[4]);
                root.available = max > 0;
                if (root.available && !writer.running)
                    root.level = current / max;
            }
        }
    }

    Process {
        id: writer
        function apply(value: real): void {
            command = ["brightnessctl", "--class=backlight", "set", Math.round(value * 100) + "%"];
            running = true;
        }
        onExited: {
            if (root.pending >= 0) {
                const next = root.pending;
                root.pending = -1;
                apply(next);
            }
        }
    }

    // Poll every 5 s, only while the panel is open. `triggeredOnStart` reads
    // once the moment the panel opens, so the slider is never stale.
    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: PanelState.open
        onTriggered: reader.running = true
    }
}
