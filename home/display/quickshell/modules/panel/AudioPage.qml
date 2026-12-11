// AudioPage — the sound panel (opened by the bar's volume icon):
//   volume slider + mute · Output device picker · microphone on/off + Input
//   device picker · the media player when something is playing.
// Depends on: config/Theme.qml, services/Audio.qml,
//             components/[Card, Glyph, IconButton, StyledText, Toggle, Icons].qml,
//             modules/panel/[DeviceStatus, MediaPlayer].qml.
// Used by:    modules/panel/Panel.qml ("audio" page).
//
// Picking a device makes it the default: PipeWire moves what's playing (or
// recording) to it, and the volume slider / mic state follow the new device.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: Theme.spacing

    // A list of devices with a radio mark on the current default.
    // `devices`: PipeWire nodes; `current`: the default one; `pick(node)`: select.
    component DevicePicker: ColumnLayout {
        id: picker
        property var devices: []
        property var current: null
        signal pick(var node)

        Layout.fillWidth: true
        spacing: 2

        Repeater {
            model: picker.devices

            Rectangle {
                id: device
                required property var modelData       // a PwNode
                readonly property bool selected: modelData === picker.current

                Layout.fillWidth: true
                implicitHeight: Theme.rowHeight
                radius: Theme.cornerRadius / 2
                color: mouse.containsMouse && !selected ? Theme.bg : "transparent"

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: picker.pick(device.modelData)
                }

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: Theme.cardPadding / 4
                        rightMargin: Theme.cardPadding / 4
                    }
                    spacing: Theme.spacing / 2

                    Glyph {
                        text: device.selected ? Icons.radioOn : Icons.radioOff
                        color: device.selected ? Theme.accent : Theme.fgDim
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: Audio.deviceName(device.modelData)
                        color: device.selected ? Theme.accent : Theme.fg
                        // Long names like "500 Series … (HD Audio) Speaker" differ
                        // at the END, so cut out the middle rather than the end.
                        elide: Text.ElideMiddle
                    }
                }
            }
        }
    }

    StyledText {
        text: "Sound"
        font.bold: true
        font.pixelSize: Theme.headerDateSize
    }

    DeviceStatus {
        Layout.fillWidth: true
        sections: ["volume"]
    }

    // ── Output ──
    Card {
        Layout.fillWidth: true
        implicitHeight: outputCol.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: outputCol
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: Theme.spacing / 2

            RowLayout {
                spacing: Theme.spacing / 2
                Glyph {
                    text: Icons.speaker
                    color: Theme.fgDim
                }
                StyledText {
                    text: "Output"
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
            }
            DevicePicker {
                devices: Audio.outputs
                current: Audio.sink
                onPick: node => Audio.setOutput(node)
            }
        }
    }

    // ── Input (microphone) ──
    Card {
        Layout.fillWidth: true
        implicitHeight: inputCol.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: inputCol
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: Theme.spacing / 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing / 2
                Glyph {
                    text: Audio.micMuted ? Icons.micOff : Icons.mic
                    color: Audio.micMuted ? Theme.danger : Theme.fgDim
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Audio.micMuted ? "Input · microphone off" : "Input"
                    color: Audio.micMuted ? Theme.danger : Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
                // On = mic live. (Toggle shows the state; Audio flips it.)
                Toggle {
                    enabled: Audio.micAvailable
                    checked: !Audio.micMuted
                    onToggled: Audio.toggleMic()
                }
            }
            DevicePicker {
                devices: Audio.inputs
                current: Audio.source
                onPick: node => Audio.setInput(node)
            }
        }
    }

    // Hides itself when no media player is running.
    MediaPlayer {
        Layout.fillWidth: true
    }
}
