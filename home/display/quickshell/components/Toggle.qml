// Toggle — an on/off switch. Doesn't change itself when clicked: it emits
// `toggled(newValue)` and the owner updates the real state (e.g. a service),
// which flows back in through `checked`. That way the switch can never show
// something different from the real Wi-Fi/Bluetooth state.
// Depends on: config/Theme.qml.
// Used by:    modules/panel/DeviceStatus.qml.
import QtQuick
import qs.config

Rectangle {
    id: root

    property bool checked: false
    signal toggled(bool value)

    implicitWidth: Theme.toggleWidth
    implicitHeight: Theme.toggleHeight
    radius: height / 2
    color: checked ? Theme.accent : Theme.bg
    opacity: enabled ? 1 : 0.4

    Behavior on color {
        ColorAnimation {
            duration: Theme.animDuration
            easing.type: Theme.animEasing
        }
    }

    // The knob slides between the two ends.
    Rectangle {
        readonly property real inset: (root.height - height) / 2
        width: root.height - Theme.toggleKnobInset * 2
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - inset : inset
        color: root.checked ? Theme.bg : Theme.fgDim

        Behavior on x {
            NumberAnimation {
                duration: Theme.animDuration
                easing.type: Theme.animEasing
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
