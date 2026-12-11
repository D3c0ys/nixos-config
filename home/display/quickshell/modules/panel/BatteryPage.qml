// BatteryPage — the battery panel (opened by the bar's battery icon):
//   charge level, charging state, time left, battery health, and the power
//   mode: Performance · Power saving · Adaptive (follows the charger).
// Depends on: config/Theme.qml, services/[Battery, PowerMode].qml,
//             components/[Card, Glyph, Meter, StyledText, Icons].qml.
// Used by:    modules/panel/Panel.qml ("battery" page).
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: Theme.spacing

    StyledText {
        text: "Battery"
        font.bold: true
        font.pixelSize: Theme.headerDateSize
    }

    // ── Status ──
    Card {
        Layout.fillWidth: true
        implicitHeight: status.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: status
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: Theme.spacing / 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing

                Glyph {
                    text: Icons.battery(Battery.percent, Battery.charging)
                    font.pixelSize: Theme.headerTimeSize
                    color: Battery.charging ? Theme.accent
                         : Battery.percent <= 15 ? Theme.danger
                         : Theme.fg
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        text: Battery.available ? Battery.percent + "%" : "No battery"
                        font.pixelSize: Theme.headerTimeSize
                        font.bold: true
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: Battery.statusText
                        color: Theme.fgDim
                        elide: Text.ElideRight
                    }
                }
            }

            Meter {
                Layout.fillWidth: true
                value: Battery.percent / 100
                fillColor: Battery.percent <= 15 && !Battery.charging ? Theme.danger : Theme.fg
            }

            // Plugged in or not, and battery health (wear) if the battery reports it.
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing / 2

                Glyph {
                    text: Battery.onBattery ? Icons.battery(Battery.percent, false) : Icons.plug
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize + 2
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Battery.onBattery ? "On battery" : "Plugged in"
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
                Glyph {
                    visible: Battery.healthSupported
                    text: Icons.batteryHealth
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize + 2
                }
                StyledText {
                    visible: Battery.healthSupported
                    text: "Health " + Math.round(Battery.health) + "%"
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
            }
        }
    }

    // ── Power mode ──
    Card {
        Layout.fillWidth: true
        implicitHeight: modes.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: modes
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: Theme.spacing / 2

            StyledText {
                text: "Power mode"
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacing / 2

                Repeater {
                    model: [
                        { mode: "performance", icon: Icons.performance, label: "Performance" },
                        { mode: "powersaver", icon: Icons.powerSaver, label: "Power saving" },
                        { mode: "adaptive", icon: Icons.adaptive, label: "Adaptive" }
                    ]

                    // One selectable tile; the chosen one is white.
                    Rectangle {
                        id: tile
                        required property var modelData
                        readonly property bool selected: PowerMode.mode === modelData.mode

                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.powerButtonHeight
                        radius: Theme.cornerRadius / 2
                        color: selected ? Theme.accent : mouse.containsMouse ? Theme.bg : "transparent"
                        border.width: selected ? 0 : 1
                        border.color: Theme.bg

                        Behavior on color {
                            ColorAnimation {
                                duration: Theme.animDuration
                                easing.type: Theme.animEasing
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: Theme.spacing / 3
                            Glyph {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.icon
                                color: tile.selected ? Theme.bg : Theme.fg
                                font.pixelSize: Theme.iconSize + 4
                            }
                            StyledText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: tile.modelData.label
                                color: tile.selected ? Theme.bg : Theme.fgDim
                                font.pixelSize: Theme.smallFontSize
                            }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: PowerMode.setMode(tile.modelData.mode)
                        }
                    }
                }
            }

            // What the chosen mode means, and what's active right now.
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
                text: {
                    const now = "Now: " + PowerMode.profileName(PowerMode.active);
                    if (PowerMode.mode === "adaptive")
                        return "Performance while plugged in, power saving on battery. " + now
                            + (Battery.onBattery ? " (on battery)" : " (plugged in)") + ".";
                    if (PowerMode.mode === "performance")
                        return "Fastest, uses the most power. " + now + ".";
                    return "Slower, longer battery life. " + now + ".";
                }
            }
        }
    }
}
