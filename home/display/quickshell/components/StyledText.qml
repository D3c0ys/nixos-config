// StyledText — Text with the theme's font and colour, so callers don't repeat them.
// Depends on: config/Theme.qml.
// Used by:    any module that shows text.
import QtQuick
import qs.config

Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
}
