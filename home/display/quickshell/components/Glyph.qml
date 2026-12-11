// Glyph — a single Nerd Font icon (not clickable; use IconButton for that).
// Depends on: config/Theme.qml.
// Used by:    modules/panel/* rows.
import QtQuick
import qs.config

Text {
    color: Theme.fg
    font.family: Theme.iconFont
    font.pixelSize: Theme.iconSize
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    Behavior on color {
        ColorAnimation {
            duration: Theme.animDuration
            easing.type: Theme.animEasing
        }
    }
}
