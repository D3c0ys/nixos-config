// Meter — a thin horizontal bar showing a 0–1 value (e.g. CPU or memory use).
// Depends on: config/Theme.qml.
// Used by:    modules/panel/SystemHealth.qml.
import QtQuick
import qs.config

Rectangle {
    id: root

    property real value: 0      // 0–1
    property color fillColor: Theme.accent

    implicitHeight: Theme.progressHeight
    radius: height / 2
    color: Theme.bg

    Rectangle {
        width: parent.width * Math.max(0, Math.min(1, root.value))
        height: parent.height
        radius: parent.radius
        color: root.fillColor

        // Glide between samples instead of jumping once a second.
        Behavior on width {
            NumberAnimation {
                duration: Theme.animDuration
                easing.type: Theme.animEasing
            }
        }
    }
}
