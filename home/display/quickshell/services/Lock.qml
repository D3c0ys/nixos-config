// Lock — the lock screen's logic: taking the decoy screenshots, locking the
// session, checking the password with PAM, counting wrong attempts and
// timing lockouts. No UI here; modules/lock/ draws it.
// Depends on: grim (screenshots), PAM service "qs-lock" (security.pam.services
//             in hosts/alephnull/default.nix; falls back to "swaylock"),
//             config/Theme.qml (attempts, timings), services/[PanelState, Niri].qml.
// Used by:    services/Power.qml (Lock button), shell.qml (started at launch),
//             modules/lock/[LockScreen, LockContent].qml,
//             niri keybind via IPC: `qs ipc call lock lock`.
//
// How a lock goes:
//   1. lock(): close any open panel, wait for it to slide away, then grim
//      takes one screenshot per monitor into $XDG_RUNTIME_DIR/qs-lock/
//      (a RAM-only folder only you can read).
//   2. The Wayland session lock starts. From here niri sends every key and
//      click to the lock surfaces only; no app can be reached.
//   3. Each surface shows its screenshot, so the screen looks unchanged.
//      Clicks do nothing. A key press "reveals": blur + password box.
//   4. Enter → PAM. Wrong → failed() (box shakes red). The
//      lockMaxAttempts-th wrong one → lockedOutNow() (box shatters) and a
//      countdown; each lockout lasts twice as long as the one before.
//   5. Right → the workspaces are put back as they were (see rememberView),
//      the blur fades back out, then the session unlocks, and the
//      screenshots are deleted.
//
// Crash-safety: the lock state, attempts and lockout end time are saved in
// state.json next to the screenshots. If the shell crashes or restarts while
// locked, niri keeps the screen locked, and the restarted shell reads the
// file and locks again straight away, with the lockout still running.
// The folder lives in RAM, so a reboot clears it.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import qs.config
import qs.services

Singleton {
    id: root

    // Folder for the screenshots and state.json. QS_LOCK_DIR overrides it
    // (used only to test the lock screen without touching the real state).
    readonly property string dir: Quickshell.env("QS_LOCK_DIR")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-lock")

    // The session lock itself is modules/lock/LockScreen.qml (made in
    // shell.qml), which follows this property.
    property bool locked: false
    property bool capturing: false     // screenshots being taken, lock about to start
    property bool revealed: false      // blurred + password box (false = looks like the desktop)
    property bool checking: false      // PAM is checking the password
    property bool unlocking: false     // password right, fading back before unlocking
    property string buffer: ""         // what's typed so far, shared by every screen
    property string message: ""        // PAM error text, if any

    // Saved in state.json (see the FileView below).
    readonly property int failures: saved.failures              // wrong attempts since the last lockout
    readonly property int attemptsLeft: Theme.lockMaxAttempts - failures
    readonly property real lockedUntil: saved.lockedUntil       // ms since epoch; 0 = not locked out

    // Seconds of lockout left. `now` only ticks while a lockout runs.
    property real now: Date.now()
    readonly property int remaining: Math.max(0, Math.ceil((lockedUntil - now) / 1000))
    readonly property bool lockedOut: remaining > 0

    signal failed          // wrong password, attempts remain → shake
    signal lockedOutNow    // wrong password, no attempts left → shatter

    function lock(): void {
        if (locked || capturing)
            return;
        PanelState.close();
        rememberView();
        capturing = true;
        captureDelay.restart();
    }

    // niri's own touchpad gestures (3-finger swipes: switch workspace,
    // scroll columns; 4-finger: overview) keep working while locked: niri
    // handles them itself, so they never reach the lock screen and there is
    // no setting to turn them off. So the layout is remembered on lock and
    // put back on unlock, while the screen is still locked; you never see
    // it move.
    // Saved per monitor: its active workspace and that workspace's focused
    // window. The focused monitor goes last, so it ends up focused again.
    function rememberView(): void {
        const active = Niri.workspaces.filter(w => w.is_active);
        active.sort((a, b) => (a.is_focused ? 1 : 0) - (b.is_focused ? 1 : 0));
        saved.view = JSON.stringify(active.map(w => [w.output, w.idx, w.active_window_id ?? 0]));
    }

    function restoreView(): void {
        let view = [];
        try {
            view = JSON.parse(saved.view);
        } catch (e) {}
        // One flat argument list: output, workspace index, window id (0 = none).
        // (Built by hand: QML's JavaScript has no Array.prototype.flat.)
        const args = [];
        for (const entry of view)
            for (const value of entry)
                args.push(String(value));
        // Focusing the window also brings its workspace and column into view;
        // if it's gone (or there was none), focus the workspace instead.
        Quickshell.execDetached(["sh", "-c",
            'niri msg action close-overview; '
            + 'while [ $# -ge 3 ]; do o=$1 i=$2 w=$3; shift 3; '
            + 'if [ "$w" = 0 ] || ! niri msg action focus-window --id "$w"; then '
            + 'niri msg action focus-monitor "$o"; niri msg action focus-workspace "$i"; fi; done',
            "sh"].concat(args));
    }

    // Called by the surfaces on every key press: shows the box and keeps it up.
    function poke(): void {
        if (unlocking)
            return;
        revealed = true;
        idle.restart();
    }

    function setBuffer(text: string): void {
        if (checking || unlocking || lockedOut)
            return;
        buffer = text;
    }

    function submit(): void {
        if (checking || unlocking || lockedOut || buffer === "")
            return;
        message = "";
        checking = true;
        idle.stop();
        if (!pam.start()) {
            checking = false;
            message = "Couldn't start PAM";
        }
    }

    function hide(): void {
        if (checking || unlocking)
            return;
        revealed = false;
        buffer = "";
        message = "";
    }

    function wrongPassword(): void {
        saved.failures += 1;
        if (saved.failures >= Theme.lockMaxAttempts) {
            saved.failures = 0;
            saved.lockouts += 1;
            now = Date.now();
            saved.lockedUntil = now + Theme.lockoutSeconds * 1000 * Math.pow(2, saved.lockouts - 1);
            lockedOutNow();
        } else {
            failed();
        }
        // The box clears the buffer itself once the shake (or the shatter)
        // has played, so the dots stay on screen while it does.
        idle.restart();
    }

    function rightPassword(): void {
        unlocking = true;
        revealed = false;       // the blur fades back to the plain screenshot...
        idle.stop();
        // Start the unlock FIRST: nothing after this line may stop it.
        unlockDelay.restart();  // ...then the real desktop takes over
        // Extras behind the lock (undo touchpad swipes). An error here is
        // logged and ignored; it must never keep you locked out.
        try {
            restoreView();
        } catch (e) {
            console.warn("Lock: couldn't restore the workspaces:", e);
        }
    }

    function finishUnlock(): void {
        locked = false;
        unlocking = false;
        buffer = "";
        message = "";
        saved.failures = 0;
        saved.lockouts = 0;
        saved.lockedUntil = 0;
        saved.locked = false;
        Quickshell.execDetached(["sh", "-c", 'rm -f "$1"/*.png', "sh", root.dir]);
    }

    // ── Taking the screenshots, then locking ──

    // Let the panel finish sliding away so it isn't in the screenshot.
    Timer {
        id: captureDelay
        interval: Theme.animDuration + 60
        onTriggered: {
            grim.command = ["sh", "-c",
                'dir="$1"; shift; mkdir -p "$dir" && chmod 700 "$dir" || exit 1; '
                + 'for o in "$@"; do grim -l 0 -o "$o" "$dir/$o.png"; done',
                "sh", root.dir].concat(Quickshell.screens.map(s => s.name));
            grim.running = true;
        }
    }

    // Whatever grim does, lock: a missing screenshot only means that screen
    // shows plain black instead of the decoy.
    Process {
        id: grim
        onExited: (code, status) => {
            if (code !== 0)
                console.warn("Lock: grim failed (" + code + "), locking without a decoy");
            root.capturing = false;
            root.revealed = false;
            root.buffer = "";
            saved.locked = true;
            root.locked = true;
        }
    }

    // ── Password check ──

    // Our own PAM service if it's installed, else swaylock's (same rules:
    // your user password via pam_unix). Read once at startup.
    property string pamService: "swaylock"
    FileView {
        path: "/etc/pam.d/qs-lock"
        printErrors: false
        onLoaded: root.pamService = "qs-lock"
    }

    PamContext {
        id: pam
        config: root.pamService

        // PAM asks for the password → hand over what was typed.
        onPamMessage: {
            if (this.responseRequired)
                this.respond(root.buffer);
        }
        onCompleted: result => {
            root.checking = false;
            if (result === PamResult.Success)
                root.rightPassword();
            else
                root.wrongPassword();
        }
        // Not a wrong password but PAM itself failing: say so, don't count it.
        onError: error => {
            root.checking = false;
            root.message = PamError.toString(error);
            root.buffer = "";
        }
    }

    Timer {
        id: unlockDelay
        interval: Theme.lockRevealDuration
        onTriggered: root.finishUnlock()
    }

    // No typing for a while → back to looking like the desktop.
    Timer {
        id: idle
        interval: Theme.lockIdleTimeout
        onTriggered: root.hide()
    }

    // Ticks only during a lockout, to drive the countdown.
    Timer {
        interval: 250
        repeat: true
        running: root.lockedUntil > 0
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            if (root.now >= root.lockedUntil) {
                saved.lockedUntil = 0;
                root.buffer = "";
            }
        }
    }

    // ── Saved state ──
    FileView {
        id: stateFile
        path: root.dir + "/state.json"
        printErrors: false
        onAdapterUpdated: Qt.callLater(writeAdapter)
        // Restarted while locked (crash, or `systemctl --user restart
        // quickshell`): lock again at once. niri has kept the screen locked
        // in the meantime.
        onLoaded: {
            root.now = Date.now();
            if (saved.locked)
                root.locked = true;
        }
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && chmod 700 "$1"', "sh", root.dir]);
        }

        JsonAdapter {
            id: saved
            property bool locked: false
            property int failures: 0
            property int lockouts: 0          // lockouts in a row; resets on a right password
            property real lockedUntil: 0
            property string view: "[]"        // the layout to restore on unlock, see rememberView()
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
        // For debugging: `qs ipc call lock state`.
        function state(): string {
            return JSON.stringify({
                locked: root.locked,
                revealed: root.revealed,
                failures: root.failures,
                lockedOutFor: root.remaining,
                pamService: root.pamService
            });
        }
    }
}
