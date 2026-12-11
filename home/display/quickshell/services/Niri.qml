// Niri — live niri state, read from `niri msg --json event-stream` (no polling:
// niri pushes one JSON line per change). Quickshell has no built-in niri module.
// Depends on: the `niri` command.
// Used by:    services/PanelState.qml (focusedOutput, for IPC),
//             modules/bar/Workspaces.qml, services/Notifs.qml (focusApp).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Every workspace on every monitor, as niri reports them:
    // { id, idx, name, output, is_active, is_focused, is_urgent, active_window_id }
    property var workspaces: []

    // Every open window: { id, title, app_id, workspace_id, is_focused,
    // focus_timestamp: { secs, nanos }, ... }
    property var windows: []

    // Name of the monitor with keyboard focus (e.g. "eDP-1"), "" until known.
    // A binding: re-evaluated automatically whenever `workspaces` is reassigned.
    readonly property string focusedOutput: workspaces.find(w => w.is_focused)?.output ?? ""

    // Workspaces of one monitor, in on-screen order.
    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx);
    }

    function focusWorkspace(ws) {
        // Focus the monitor first, so clicking a bar on the other screen works too.
        Quickshell.execDetached(["sh", "-c",
            'niri msg action focus-monitor "$1" && niri msg action focus-workspace "$2"',
            "sh", ws.output, String(ws.idx)]);
    }

    // Lower-case letters and digits only, so "Discord", "discord" and
    // "com.discordapp.Discord" can be compared.
    function normalize(s: string): string {
        return (s ?? "").toLowerCase().replace(/[^a-z0-9]/g, "");
    }

    // The most recently used window of an app, given names that might identify
    // it (a notification's desktop entry and app name), or null. A window
    // matches if its app_id equals a name, or one contains the other, or the
    // last dotted part matches ("org.mozilla.firefox" → "firefox").
    function findAppWindow(names: var): var {
        // Each name, plus its last dotted part. (A plain loop: this JS engine
        // has no Array.flatMap.)
        const wanted = [];
        for (const name of Array.from(names)) {
            if (!name)
                continue;
            for (const candidate of [normalize(name), normalize(name.split(".").pop())])
                if (candidate.length > 2)
                    wanted.push(candidate);
        }
        if (wanted.length === 0)
            return null;
        const matches = windows.filter(w => {
            const id = normalize(w.app_id);
            return id && wanted.some(n => id === n || id.includes(n) || n.includes(id));
        });
        if (matches.length === 0)
            return null;
        const stamp = w => (w.focus_timestamp?.secs ?? 0) * 1e9 + (w.focus_timestamp?.nanos ?? 0);
        matches.sort((a, b) => stamp(b) - stamp(a));
        return matches[0];
    }

    // Focus that window (switching workspace/monitor as needed). False if none.
    function focusApp(names: var): bool {
        const win = findAppWindow(names);
        if (!win)
            return false;
        Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", String(win.id)]);
        return true;
    }

    function handle(event) {
        if (event.WindowsChanged) {
            windows = event.WindowsChanged.windows;
        } else if (event.WindowOpenedOrChanged) {
            const win = event.WindowOpenedOrChanged.window;
            // A newly focused window means every other one is no longer focused.
            const others = windows.filter(w => w.id !== win.id)
                .map(w => win.is_focused ? Object.assign({}, w, { is_focused: false }) : w);
            windows = others.concat([win]);
        } else if (event.WindowClosed) {
            windows = windows.filter(w => w.id !== event.WindowClosed.id);
        } else if (event.WindowFocusChanged) {
            const id = event.WindowFocusChanged.id;   // null = nothing focused
            windows = windows.map(w => Object.assign({}, w, { is_focused: w.id === id }));
        } else if (event.WindowFocusTimestampChanged) {
            const e = event.WindowFocusTimestampChanged;
            windows = windows.map(w => w.id === e.id ? Object.assign({}, w, { focus_timestamp: e.focus_timestamp }) : w);
        } else if (event.WorkspacesChanged) {
            workspaces = event.WorkspacesChanged.workspaces;
        } else if (event.WorkspaceActivated) {
            const id = event.WorkspaceActivated.id;
            const focused = event.WorkspaceActivated.focused;
            const target = workspaces.find(w => w.id === id);
            if (!target)
                return;
            workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === target.output ? w.id === id : w.is_active,
                is_focused: focused ? w.id === id : w.is_focused
            }));
        } else if (event.WorkspaceUrgencyChanged) {
            const e = event.WorkspaceUrgencyChanged;
            workspaces = workspaces.map(w => w.id === e.id ? Object.assign({}, w, { is_urgent: e.urgent }) : w);
        }
    }

    Process {
        id: stream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    root.handle(JSON.parse(data));
                } catch (e) {
                    console.warn("niri event-stream: bad line:", data);
                }
            }
        }
        // Reconnect if the stream drops (e.g. niri restarted).
        onExited: reconnect.start()
    }

    Timer {
        id: reconnect
        interval: 1000
        onTriggered: stream.running = true
    }
}
