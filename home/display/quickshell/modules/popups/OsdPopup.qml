// OsdPopup — the on-screen display that slides UP out of the bottom edge of the
// frame, centred, when volume, mute, mic or brightness changes.
//   volume:     icon (click = mute/unmute) · slider · percent
//   brightness: icon · slider · percent
//   mic:        icon (click = mic on/off) · "Microphone on/off" · device name
// It's interactive: drag the slider or click the icon, and hovering keeps it open.
// Depends on: config/Theme.qml, services/[Osd, Audio, Brightness, PanelState, Niri].qml,
//             components/[Drawer, IconButton, Slider, StyledText, Icons].qml.
// Used by:    modules/Drawers.qml (bottom edge, centred in the frame, part of the input mask).
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Drawer {
    id: root

    required property string screenName

    // Only the focused monitor shows the OSD.
    readonly property bool isFocusedScreen: Niri.focusedOutput === "" || Niri.focusedOutput === screenName

    edge: "bottom"
    bodyWidth: Theme.osdWidth
    openHeight: row.implicitHeight + Theme.cardPadding * 2
    open: Osd.shown && isFocusedScreen && !PanelState.open

    // Tells the service the mouse is over us, which holds the hide timer.
    HoverHandler {
        onHoveredChanged: Osd.hovered = hovered
    }

    RowLayout {
        id: row
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: Theme.cardPadding
            rightMargin: Theme.cardPadding
        }
        height: Theme.rowHeight
        spacing: Theme.spacing

        IconButton {
            Layout.preferredWidth: Theme.rowHeight
            Layout.fillHeight: true
            iconSize: Theme.iconSize + 4
            icon: Osd.kind === "brightness" ? Icons.brightness
                : Osd.kind === "mic" ? (Audio.micMuted ? Icons.micOff : Icons.mic)
                : Icons.volume(Audio.volume, Audio.muted)
            color: (Osd.kind === "mic" && Audio.micMuted) || (Osd.kind === "volume" && Audio.muted)
                ? Theme.danger : Theme.fg
            onClicked: {
                if (Osd.kind === "volume")
                    Audio.toggleMute();
                else if (Osd.kind === "mic")
                    Audio.toggleMic();
            }
        }

        // ── Volume / brightness: slider + percent ──
        Slider {
            Layout.fillWidth: true
            visible: Osd.kind !== "mic"
            value: Osd.kind === "brightness" ? Brightness.level : Audio.volume
            onMoved: value => {
                if (Osd.kind === "brightness") {
                    Brightness.set(value);
                    Osd.show("brightness");   // keep it open while dragging
                } else {
                    Audio.setVolume(value);   // Osd re-shows itself on the change
                }
            }
        }
        StyledText {
            Layout.preferredWidth: Theme.valueLabelWidth
            visible: Osd.kind !== "mic"
            horizontalAlignment: Text.AlignRight
            text: Osd.kind === "volume" && Audio.muted ? "Muted"
                : Math.round((Osd.kind === "brightness" ? Brightness.level : Audio.volume) * 100) + "%"
        }

        // ── Mic: state + device ──
        ColumnLayout {
            Layout.fillWidth: true
            visible: Osd.kind === "mic"
            spacing: 0

            StyledText {
                Layout.fillWidth: true
                text: Audio.micMuted ? "Microphone off" : "Microphone on"
                color: Audio.micMuted ? Theme.danger : Theme.fg
                font.bold: true
            }
            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: Audio.micName
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
                elide: Text.ElideRight
            }
        }
    }
}
