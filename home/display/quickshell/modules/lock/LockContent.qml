// LockContent — what one monitor shows while locked.
// Depends on: services/Lock.qml (state, password check), config/Theme.qml,
//             components/[StyledText, Glyph, Icons].qml, modules/lock/Shatter.qml.
// Used by:    modules/lock/LockScreen.qml (one per monitor).
//
// Looks: a screenshot of the desktop taken just before locking, so the
// screen seems untouched (a decoy). Nothing reacts to the mouse. The first
// key press blurs it and shows the password box; the key counts as typed if
// it's a character. Then:
//   Enter, wrong       → the box tints red, shakes, clears.
//   last attempt wrong → the box cracks and shatters, and a countdown shows.
//   Enter, right       → the blur fades back out, then the session unlocks.
//   Escape / 15 s idle → back to the plain decoy.
//
// The typed text lives in Lock.buffer, shared by every monitor: an
// invisible TextInput does the typing (so editing keys work as usual) and
// mirrors itself into the buffer. The box only draws dots.
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property string screenName

    property bool errorShown: false     // red tint on the box
    property bool shattering: false     // box breaking; the countdown waits for it

    // ── The decoy ──

    Image {
        id: shot
        anchors.fill: parent
        source: root.screenName ? "file://" + Lock.dir + "/" + root.screenName + ".png" : ""
        cache: false            // the same path holds a new screenshot each lock
        asynchronous: false     // be there on the very first frame
        fillMode: Image.Stretch
        // Drawn by `blurred` instead while there's any blur, see below.
        visible: !blurred.visible
    }

    // At rest (no blur) the plain image is shown, pixel for pixel as the
    // desktop was; the effect only runs while blurring in or out.
    MultiEffect {
        id: blurred
        anchors.fill: parent
        source: shot
        visible: blur > 0
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: Theme.lockBlur
        blur: Lock.revealed ? 1 : 0
        brightness: Lock.revealed ? -0.15 : 0

        Behavior on blur {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }
        Behavior on brightness {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    // Swallows every click, scroll and hover. Nothing else would get them
    // anyway (the session lock routes all input here), but this keeps the
    // keyboard focus on the hidden input whatever you click.
    // BlankCursor hides the pointer: the screenshot has none either (grim
    // leaves it out), and a pointer gliding over a "desktop" that ignores it
    // would give the decoy away.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        onPressed: input.forceActiveFocus()
        onWheel: wheel => wheel.accepted = true
    }

    // ── Typing ──

    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        readOnly: Lock.checking || Lock.unlocking || Lock.lockedOut || root.shattering

        Component.onCompleted: forceActiveFocus()
        onTextChanged: if (text !== Lock.buffer) Lock.setBuffer(text)

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                Lock.hide();
                event.accepted = true;
                return;
            }
            const wasHidden = !Lock.revealed;
            Lock.poke();
            // Enter on the decoy only reveals; it doesn't submit nothing.
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (!wasHidden)
                    Lock.submit();
                event.accepted = true;
            }
        }

        // Another monitor typed, or the buffer was cleared: follow it.
        Connections {
            target: Lock
            function onBufferChanged(): void {
                if (input.text !== Lock.buffer)
                    input.text = Lock.buffer;
            }
        }
    }

    // ── The password box ──

    // Above the box: whose session this is.
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: holder.top
        anchors.bottomMargin: Theme.spacing
        opacity: holder.opacity
        text: Quickshell.env("USER") ?? ""
        color: Theme.fg
    }

    Item {
        id: holder
        anchors.centerIn: parent
        width: Theme.lockBoxWidth
        height: Theme.lockBoxHeight

        readonly property bool shown: Lock.revealed && !Lock.lockedOut && !Lock.unlocking
        opacity: shown ? 1 : 0
        scale: shown ? 1 : 0.94

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutBack
            }
        }

        Rectangle {
            id: box
            width: parent.width
            height: parent.height
            radius: Theme.lockBoxRadius
            color: root.errorShown ? Qt.rgba(Theme.lockError.r, Theme.lockError.g, Theme.lockError.b, 0.35) : Theme.lockBox
            transform: Translate {
                id: shakeOffset
            }

            Behavior on color {
                ColorAnimation {
                    duration: Theme.animDuration
                }
            }

            Glyph {
                anchors.left: parent.left
                anchors.leftMargin: Theme.cardPadding + 4
                anchors.verticalCenter: parent.verticalCenter
                text: Icons.lock
                color: root.errorShown ? Theme.lockError : Theme.fgDim
            }

            StyledText {
                anchors.centerIn: parent
                visible: Lock.buffer === ""
                text: Lock.message || "Password"
                color: Theme.fgDim
            }

            // One dot per character typed. Pulses while PAM checks.
            Row {
                id: dots
                anchors.centerIn: parent
                spacing: Theme.lockDotSize * 0.6

                SequentialAnimation on opacity {
                    running: Lock.checking
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) dots.opacity = 1
                    NumberAnimation { to: 0.3; duration: 380; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 380; easing.type: Easing.InOutSine }
                }

                Repeater {
                    model: Math.min(Lock.buffer.length, Theme.lockMaxDots)

                    Rectangle {
                        width: Theme.lockDotSize
                        height: Theme.lockDotSize
                        radius: width / 2
                        color: root.errorShown ? Theme.lockError : Theme.accent
                        // Pop in as it's typed.
                        scale: 0
                        Component.onCompleted: scale = 1
                        Behavior on scale {
                            NumberAnimation {
                                duration: 120
                                easing.type: Easing.OutBack
                            }
                        }
                    }
                }
            }
        }
    }

    // Below the box: attempts left after a wrong one.
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: holder.bottom
        anchors.topMargin: Theme.spacing
        opacity: holder.opacity * (Lock.failures > 0 ? 1 : 0)
        text: Lock.attemptsLeft === 1 ? "1 attempt left" : Lock.attemptsLeft + " attempts left"
        color: Lock.attemptsLeft === 1 ? Theme.lockError : Theme.fgDim
        font.pixelSize: Theme.smallFontSize
    }

    // The breaking box. A sibling of `holder`, not inside it, so it stays
    // visible while the holder fades out (lockout has already begun).
    Shatter {
        id: shatter
        x: holder.x
        y: holder.y
        width: holder.width
        height: holder.height
        source: box
        radius: Theme.lockBoxRadius
        onFinished: {
            root.shattering = false;
            root.errorShown = false;
            Lock.buffer = "";
        }
    }

    // ── Lockout countdown ──

    Column {
        anchors.centerIn: parent
        spacing: Theme.spacing / 2
        readonly property bool shown: Lock.revealed && Lock.lockedOut && !root.shattering
        opacity: shown ? 1 : 0
        scale: shown ? 1 : 0.9

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Too many attempts"
            color: Theme.lockError
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.floor(Lock.remaining / 60) + ":" + String(Lock.remaining % 60).padStart(2, "0")
            color: Theme.accent
            font.pixelSize: Theme.lockCountdownSize
            font.weight: Font.Light
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "until you can try again"
            color: Theme.fgDim
            font.pixelSize: Theme.smallFontSize
        }
    }

    // ── Reactions ──

    // Wrong password: red, shake, then clear.
    SequentialAnimation {
        id: shake
        readonly property int step: Theme.lockShakeDuration / 6

        ScriptAction { script: root.errorShown = true }
        NumberAnimation { target: shakeOffset; property: "x"; to: -16; duration: shake.step; easing.type: Easing.OutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: 14; duration: shake.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: -10; duration: shake.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: 6; duration: shake.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: -3; duration: shake.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: shake.step; easing.type: Easing.OutQuad }
        ScriptAction { script: Lock.buffer = "" }
        PauseAnimation { duration: 500 }
        ScriptAction { script: root.errorShown = false }
    }

    Connections {
        target: Lock

        function onFailed(): void {
            shake.restart();
        }
        function onLockedOutNow(): void {
            shake.stop();
            shakeOffset.x = 0;
            root.errorShown = true;
            root.shattering = true;
            shatter.start();
        }
    }
}
