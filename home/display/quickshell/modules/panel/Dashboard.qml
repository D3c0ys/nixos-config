// Dashboard — the main panel page (NixOS button / tap Super), top to bottom:
//   header (time + date) · calendar · device status (volume, brightness,
//   Wi-Fi, Bluetooth) · system (CPU, memory, battery, network) · media player ·
//   notifications.
// (No power row: the bar's power button opens the power drawer on the left.)
// Depends on: config/Theme.qml,
//             modules/panel/[Header, Calendar, DeviceStatus, SystemHealth, MediaPlayer, Notifications].qml.
// Used by:    modules/panel/Panel.qml ("dashboard" page).
import QtQuick
import QtQuick.Layouts
import qs.config

ColumnLayout {
    spacing: Theme.spacing

    Header {
        Layout.fillWidth: true
        Layout.bottomMargin: Theme.spacing / 2
    }

    Calendar {
        Layout.fillWidth: true
    }

    // Battery lives in the System card below, so it's left out here.
    DeviceStatus {
        Layout.fillWidth: true
        sections: ["volume", "brightness", "wifi", "bluetooth"]
    }

    SystemHealth {
        Layout.fillWidth: true
    }

    MediaPlayer {
        Layout.fillWidth: true
    }

    Notifications {
        Layout.fillWidth: true
    }
}
