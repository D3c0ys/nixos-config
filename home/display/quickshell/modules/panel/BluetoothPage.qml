// BluetoothPage — the Bluetooth panel (opened by the bar's Bluetooth icon):
//   on/off · your paired devices (click to connect / disconnect, battery level
//   if the device reports it, forget) · nearby devices (click to pair + connect).
// Depends on: config/Theme.qml, services/Bluetooth.qml,
//             components/[Card, Glyph, IconButton, StyledText, Icons].qml,
//             modules/panel/DeviceStatus.qml.
// Used by:    modules/panel/Panel.qml ("bluetooth" page).
//
// Searching for nearby devices only runs while this page exists (the panel's
// Loader creates it on open and destroys it on close).
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth as QsBt
import qs.config
import qs.services
import qs.components

ColumnLayout {
    id: root

    spacing: Theme.spacing

    Component.onCompleted: Bluetooth.setDiscovering(true)
    Component.onDestruction: Bluetooth.setDiscovering(false)

    // Turning Bluetooth on while the page is open: start searching then.
    Connections {
        target: Bluetooth
        function onEnabledChanged() {
            if (Bluetooth.enabled)
                Bluetooth.setDiscovering(true);
        }
    }

    // One device row: icon · name + status · actions on the right.
    component DeviceRow: Rectangle {
        id: row
        required property var modelData          // a BluetoothDevice
        readonly property var device: modelData
        readonly property bool busy: device.pairing
            || device.state === QsBt.BluetoothDeviceState.Connecting
            || device.state === QsBt.BluetoothDeviceState.Disconnecting

        Layout.fillWidth: true
        implicitHeight: Theme.rowHeight + 4
        radius: Theme.cornerRadius / 2
        color: mouse.containsMouse ? Theme.bg : "transparent"

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: !row.busy
            onClicked: {
                if (row.device.paired)
                    Bluetooth.toggleConnection(row.device);
                else
                    Bluetooth.pair(row.device);
            }
        }

        RowLayout {
            anchors {
                fill: parent
                leftMargin: Theme.cardPadding / 4
                rightMargin: Theme.cardPadding / 4
            }
            spacing: Theme.spacing / 2

            Glyph {
                Layout.preferredWidth: Theme.rowHeight - 8
                text: Icons.bluetoothDevice(row.device.icon)
                color: row.device.connected ? Theme.accent : Theme.fg
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: Bluetooth.label(row.device)
                    font.bold: row.device.connected
                    color: row.device.connected ? Theme.accent : Theme.fg
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: row.device.pairing ? "Pairing…"
                        : row.device.state === QsBt.BluetoothDeviceState.Connecting ? "Connecting…"
                        : row.device.state === QsBt.BluetoothDeviceState.Disconnecting ? "Disconnecting…"
                        : row.device.connected ? "Connected"
                        : row.device.paired ? "Paired"
                        : "Click to pair"
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
            }
            // Battery level of e.g. headphones, if reported (0–1).
            StyledText {
                visible: row.device.connected && row.device.batteryAvailable
                text: Math.round(row.device.battery * 100) + "%"
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }
            IconButton {
                visible: row.device.paired && !row.device.connected
                icon: Icons.forget
                iconSize: Theme.smallFontSize + 2
                color: Theme.fgDim
                hoverColor: Theme.danger
                onClicked: Bluetooth.forget(row.device)
            }
        }
    }

    StyledText {
        text: "Bluetooth"
        font.bold: true
        font.pixelSize: Theme.headerDateSize
    }

    DeviceStatus {
        Layout.fillWidth: true
        sections: ["bluetooth"]
    }

    // ── Paired devices ──
    Card {
        Layout.fillWidth: true
        visible: Bluetooth.enabled
        implicitHeight: pairedCol.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: pairedCol
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: 2

            StyledText {
                Layout.bottomMargin: Theme.spacing / 2
                text: Bluetooth.paired.length > 0 ? "My devices" : "No paired devices"
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }
            Repeater {
                model: Bluetooth.paired
                DeviceRow {}
            }
        }
    }

    // ── Nearby (not paired) ──
    Card {
        Layout.fillWidth: true
        visible: Bluetooth.enabled
        implicitHeight: nearbyCol.implicitHeight + Theme.cardPadding * 2

        ColumnLayout {
            id: nearbyCol
            anchors {
                fill: parent
                margins: Theme.cardPadding
            }
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: Theme.spacing / 2
                spacing: Theme.spacing / 2
                Glyph {
                    text: Icons.search
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize + 2
                }
                StyledText {
                    Layout.fillWidth: true
                    text: Bluetooth.discovering
                        ? (Bluetooth.nearby.length > 0 ? "Nearby devices" : "Searching for devices…")
                        : "Nearby devices"
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
            }
            Repeater {
                model: Bluetooth.nearby
                DeviceRow {}
            }
        }
    }
}
