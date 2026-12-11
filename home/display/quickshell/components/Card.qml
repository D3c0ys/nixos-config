// Card — a rounded, slightly lighter box that groups related things in the panel.
// Children go inside; set `implicitHeight` from your content.
// Depends on: config/Theme.qml.
// Used by:    modules/panel/DeviceStatus.qml, modules/panel/PowerMenu.qml (and later pages).
import QtQuick
import qs.config

Rectangle {
    color: Theme.surface
    radius: Theme.cornerRadius
}
