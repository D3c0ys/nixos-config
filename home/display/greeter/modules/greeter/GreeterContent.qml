// GreeterContent — what one monitor shows at the login screen.
// Depends on: services/Greeter.qml, config/Theme.qml, components/[StyledText,
//             Glyph, Icons, IconButton].qml, modules/lock/Shatter.qml
//             (the last three are copied from ../quickshell at build time).
// Used by:    modules/greeter/GreeterWindow.qml.
//
// A blurred, dimmed wallpaper with a big clock. The first key press lifts the
// clock and brings in the pill box: username first, then password.
//   Enter on the username → the box switches to the password.
//   Enter, wrong password → red tint, shake, clear.
//   Last attempt wrong    → the box shatters; a countdown follows.
//   Escape                → password → back to username → box hidden.
// `primary` marks the monitor that gets the keyboard and the power buttons.
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.lock

Item {
    id: root

    property bool primary: false

    property bool errorShown: false
    property bool shattering: false

    readonly property bool passwordStage: Greeter.stage === "password"
    readonly property bool boxShown: Greeter.revealed && !Greeter.lockedOut && Greeter.stage !== "starting"

    function focusInput(): void {
        input.forceActiveFocus();
    }

    // ── Background ──

    Image {
        id: wallpaper
        anchors.fill: parent
        source: "file://" + Quickshell.shellPath("wallpaper.png")
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: Theme.lockBlur
        blur: 1
        brightness: Theme.greeterDim
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: {
            Greeter.poke();
            root.focusInput();
        }
    }

    // ── Clock ──

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        id: clockColumn
        anchors.horizontalCenter: parent.horizontalCenter
        // Centred on the screen; lifted when the box is up.
        y: (parent.height - height) / 2 - (root.boxShown || Greeter.lockedOut ? Theme.greeterClockLift + Theme.lockBoxHeight : 0)
        spacing: 0

        Behavior on y {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.accent
            font.pixelSize: Theme.greeterClockSize
            font.weight: Font.Light
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
            color: Theme.fg
            font.pixelSize: Theme.greeterDateSize
        }
    }

    // ── Typing ──
    // A real TextInput: shown as text in the username box; hidden in the
    // password box, where dots are drawn instead.

    // Above the box: whose password it's asking for.
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: holder.top
        anchors.bottomMargin: Theme.spacing
        opacity: root.passwordStage ? holder.opacity : 0
        text: Greeter.username
        color: Theme.fg

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animDuration
            }
        }
    }

    Item {
        id: holder
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 + Theme.spacing
        width: Theme.lockBoxWidth
        height: Theme.lockBoxHeight

        opacity: root.boxShown ? 1 : 0
        scale: root.boxShown ? 1 : 0.94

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
            color: root.errorShown ? Qt.rgba(Theme.lockError.r, Theme.lockError.g, Theme.lockError.b, 0.35) : Theme.greeterBox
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
                text: root.passwordStage ? Icons.lock : Icons.account
                color: root.errorShown ? Theme.lockError : Theme.fgDim
            }

            // Placeholder (or greetd's message) while empty.
            StyledText {
                anchors.centerIn: parent
                visible: Greeter.buffer === ""
                text: Greeter.message || (root.passwordStage ? "Password" : "Username")
                color: Theme.fgDim
            }

            TextInput {
                id: input
                anchors.centerIn: parent
                width: parent.width - 2 * (Theme.cardPadding + Theme.iconSize + Theme.spacing)
                horizontalAlignment: TextInput.AlignHCenter
                clip: true
                focus: root.primary
                opacity: root.passwordStage ? 0 : 1
                echoMode: root.passwordStage ? TextInput.Password : TextInput.Normal
                readOnly: Greeter.busy || Greeter.lockedOut || root.shattering || Greeter.stage === "starting"
                color: Theme.accent
                selectionColor: Theme.accent
                selectedTextColor: Theme.bg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2
                cursorVisible: !root.passwordStage && activeFocus

                onTextChanged: if (text !== Greeter.buffer) Greeter.setBuffer(text)

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        Greeter.back();
                        event.accepted = true;
                        return;
                    }
                    const wasHidden = !Greeter.revealed;
                    Greeter.poke();
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (!wasHidden)
                            Greeter.submit();
                        event.accepted = true;
                    }
                }

                Connections {
                    target: Greeter
                    function onBufferChanged(): void {
                        if (input.text !== Greeter.buffer)
                            input.text = Greeter.buffer;
                    }
                }
            }

            // Password dots. Pulse while greetd checks.
            Row {
                id: dots
                anchors.centerIn: parent
                visible: root.passwordStage
                spacing: Theme.lockDotSize * 0.6

                SequentialAnimation on opacity {
                    running: Greeter.busy && root.passwordStage
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) dots.opacity = 1
                    NumberAnimation { to: 0.3; duration: 380; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 380; easing.type: Easing.InOutSine }
                }

                Repeater {
                    model: root.passwordStage ? Math.min(Greeter.buffer.length, Theme.lockMaxDots) : 0

                    Rectangle {
                        width: Theme.lockDotSize
                        height: Theme.lockDotSize
                        radius: width / 2
                        color: root.errorShown ? Theme.lockError : Theme.accent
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

    // Below the box: attempts left, or how to go back.
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: holder.bottom
        anchors.topMargin: Theme.spacing
        opacity: holder.opacity * (root.passwordStage ? 1 : 0)
        text: Greeter.failures === 0 ? "Esc to change user"
            : Greeter.attemptsLeft === 1 ? "1 attempt left" : Greeter.attemptsLeft + " attempts left"
        color: Greeter.failures > 0 && Greeter.attemptsLeft === 1 ? Theme.lockError : Theme.fgDim
        font.pixelSize: Theme.smallFontSize
    }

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
            Greeter.buffer = "";
        }
    }

    // ── Lockout countdown (where the box was) ──

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: holder.y
        spacing: Theme.spacing / 2
        readonly property bool shown: Greeter.lockedOut && !root.shattering
        opacity: shown ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.lockRevealDuration
                easing.type: Easing.OutCubic
            }
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Too many attempts. Try again in"
            color: Theme.lockError
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Math.floor(Greeter.remaining / 60) + ":" + String(Greeter.remaining % 60).padStart(2, "0")
            color: Theme.accent
            font.pixelSize: Theme.lockCountdownSize
            font.weight: Font.Light
        }
    }

    // ── Starting the session ──

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        y: holder.y + (holder.height - height) / 2
        opacity: Greeter.stage === "starting" ? 1 : 0
        text: "Welcome, " + Greeter.username
        color: Theme.fg

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.lockRevealDuration
            }
        }
    }

    // ── Power buttons (primary monitor, bottom right) ──

    Row {
        visible: root.primary
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacing * 2
        spacing: Theme.spacing * 2

        Repeater {
            model: [
                { icon: Icons.suspend, cmd: ["systemctl", "suspend"] },
                { icon: Icons.reboot, cmd: ["systemctl", "reboot"] },
                { icon: Icons.power, cmd: ["systemctl", "poweroff"] }
            ]

            IconButton {
                required property var modelData
                icon: modelData.icon
                iconSize: Theme.iconSize + 4
                color: Theme.fgDim
                onClicked: Quickshell.execDetached(modelData.cmd)
            }
        }
    }

    // ── Reactions ──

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
        ScriptAction { script: Greeter.buffer = "" }
        PauseAnimation { duration: 500 }
        ScriptAction { script: root.errorShown = false }
    }

    Connections {
        target: Greeter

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
