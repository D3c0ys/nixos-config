// Slider — a horizontal 0–1 slider. Click or drag to change; scroll for ±5%.
// Like Toggle, it emits `moved(value)` and the owner applies it to the real
// state, which flows back in through `value`.
// Depends on: config/Theme.qml.
// Used by:    modules/panel/DeviceStatus.qml.
import QtQuick
import qs.config

Item {
    id: root

    property real value: 0          // 0–1, shown
    signal moved(real value)

    implicitHeight: Theme.sliderHandle
    opacity: enabled ? 1 : 0.4

    // The groove.
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.sliderTrack
        radius: height / 2
        color: Theme.bg

        // The filled part, up to the handle.
        Rectangle {
            width: handle.x + handle.width / 2
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }

    Rectangle {
        id: handle
        width: Theme.sliderHandle
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(1, root.value)) * (root.width - width)
        color: mouse.pressed || mouse.containsMouse ? Theme.accent : Theme.fg
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function emitAt(x: real): void {
            const v = (x - handle.width / 2) / (root.width - handle.width);
            root.moved(Math.max(0, Math.min(1, v)));
        }

        onPressed: mouse => emitAt(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                emitAt(mouse.x);
        }
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
