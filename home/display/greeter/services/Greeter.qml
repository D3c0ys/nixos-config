// Greeter — the login screen's logic: username → password → start niri,
// through greetd. No UI here; modules/greeter/ draws it.
// Depends on: greetd (Quickshell.Services.Greetd), config/Theme.qml.
// Used by:    modules/greeter/[GreeterWindow, GreeterContent].qml.
//
// The flow, as greetd sees it:
//   1. createSession(username): greetd starts PAM for that user.
//   2. PAM asks for the password (authMessage, responseRequired) → we show
//      the password box, and respond() with what's typed.
//   3. Right → readyToLaunch → launch(niri-session). Once greetd confirms
//      (launched), this greeter's niri quits, and greetd starts your session.
//      Wrong → authFailure: the box shakes red and a fresh session is made
//      for the next try. The lockMaxAttempts-th wrong one shatters the box
//      and starts a lockout (30 s, doubling), as on the lock screen.
//
// Unlike the lock screen, nothing is saved: a crashed greeter is restarted
// by greetd from scratch.
//
// QS_GREETER_TEST=1 fakes greetd (password "test" works) so the screen can be
// previewed in a normal session without logging anyone in.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Greetd
import qs.config

Singleton {
    id: root

    readonly property bool testing: Quickshell.env("QS_GREETER_TEST") === "1"

    // The session to start: niri-session, as an exact store path passed in by
    // the greeter's niri config (hosts/alephnull/greeter.nix), so it doesn't
    // depend on PATH at login. Falls back to the plain name.
    readonly property var sessionCommand: [Quickshell.env("QS_GREETER_SESSION") || "niri-session"]

    property string stage: "user"      // "user" → "password" → "starting"
    property bool revealed: false      // box shown (false = clock only)
    property bool busy: false          // waiting for greetd / PAM
    property string username: ""
    property string buffer: ""         // what's typed in the current stage, shared by every screen
    property string message: ""        // error text from greetd / PAM

    property int failures: 0
    property int lockouts: 0
    property real lockedUntil: 0
    property real now: Date.now()
    readonly property int attemptsLeft: Theme.lockMaxAttempts - failures
    readonly property int remaining: Math.max(0, Math.ceil((lockedUntil - now) / 1000))
    readonly property bool lockedOut: remaining > 0

    signal failed          // wrong password → shake
    signal lockedOutNow    // last attempt wrong → shatter

    function poke(): void {
        if (stage === "starting")
            return;
        revealed = true;
        idle.restart();
    }

    function setBuffer(text: string): void {
        if (busy || lockedOut || stage === "starting")
            return;
        buffer = text;
    }

    function submit(): void {
        if (busy || lockedOut || stage === "starting")
            return;
        message = "";
        if (stage === "user") {
            const name = buffer.trim();
            if (name === "")
                return;
            username = name;
            busy = true;
            startSession();
        } else if (stage === "password") {
            if (buffer === "")
                return;
            busy = true;
            idle.stop();
            if (testing)
                fakeCheck.restart();
            else
                Greetd.respond(buffer);
        }
    }

    // Escape: from the password box back to the username (keeping it typed);
    // from the username box, hide the box.
    function back(): void {
        if (busy || lockedOut || stage === "starting")
            return;
        if (stage === "password") {
            cancel();
            stage = "user";
            buffer = username;
            message = "";
        } else {
            revealed = false;
            buffer = "";
            message = "";
        }
    }

    function startSession(): void {
        if (testing) {
            fakeAsk.restart();
            return;
        }
        cancel();
        Greetd.createSession(username);
    }

    function cancel(): void {
        if (!testing && Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
    }

    function wrongPassword(): void {
        failures += 1;
        if (failures >= Theme.lockMaxAttempts) {
            failures = 0;
            lockouts += 1;
            now = Date.now();
            lockedUntil = now + Theme.lockoutSeconds * 1000 * Math.pow(2, lockouts - 1);
            lockedOutNow();
        } else {
            failed();
        }
        idle.restart();
        // greetd ends the session on a failure; open a new one for the next try.
        startSession();
    }

    function launch(): void {
        stage = "starting";
        busy = true;
        revealed = false;
        if (testing) {
            console.log("Greeter (test): would launch", JSON.stringify(sessionCommand), "for", username);
            return;
        }
        // quit = false: this shell stays up until greetd confirms, then
        // `launched` quits niri (the greeter's compositor), and with it us.
        Greetd.launch(sessionCommand, [], false);
    }

    Connections {
        target: root.testing ? null : Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (responseRequired) {
                // PAM wants the password (the only question pam_unix asks).
                if (root.stage === "user") {
                    root.stage = "password";
                    root.buffer = "";
                }
                root.busy = false;
            } else if (message !== "") {
                // Information or warning from PAM, e.g. "password expires soon".
                root.message = message;
            }
        }
        function onAuthFailure(message: string): void {
            root.busy = false;
            root.wrongPassword();
        }
        function onReadyToLaunch(): void {
            root.busy = false;
            root.launch();
        }
        function onLaunched(): void {
            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
        }
        function onError(error: string): void {
            // greetd itself failed (not a wrong password): show it, start over.
            root.busy = false;
            root.message = error;
            root.stage = "user";
            root.buffer = root.username;
        }
    }

    // ── Test mode stand-ins for greetd ──
    Timer {
        id: fakeAsk
        interval: 150
        onTriggered: {
            if (root.stage === "user") {
                root.stage = "password";
                root.buffer = "";
            }
            root.busy = false;
        }
    }
    Timer {
        id: fakeCheck
        interval: 900
        onTriggered: {
            root.busy = false;
            if (root.buffer === "test")
                root.launch();
            else
                root.wrongPassword();
        }
    }

    // No typing for a while → back to the clock. The username stays.
    Timer {
        id: idle
        interval: Theme.lockIdleTimeout
        onTriggered: {
            if (root.busy || root.stage === "starting")
                return;
            root.revealed = false;
            if (root.stage === "password")
                root.buffer = "";
        }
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
                root.lockedUntil = 0;
                root.buffer = "";
            }
        }
    }
}
