// Clock — the time stacked vertically to fit the narrow bar:  14
//                                                            20
// Hover it to open the calendar panel beside it; click to pin it open.
// Depends on: config/Theme.qml, services/PanelState.qml, components/StyledText.qml.
// Used by:    modules/bar/Bar.qml.
//
// SystemClock with Minutes precision ticks exactly once a minute, on the
// minute, so the bar redraws 60× less than a per-second clock would.
// (The panel header, which shows seconds, gets its own second-precision clock.)
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

Item {
    id: root

    required property string screenName

    readonly property bool active: PanelState.isOpenOn(screenName) && PanelState.source === "calendar"
    readonly property color textColor: active || mouse.containsMouse ? Theme.accent : Theme.fg

    // Full bar width, so the whole row is clickable, not just the digits.
    implicitWidth: Theme.barWidth
    implicitHeight: digits.implicitHeight

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        id: digits
        anchors.horizontalCenter: parent.horizontalCenter

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH")
            color: root.textColor
            font.pixelSize: Theme.clockFontSize
            font.bold: true
        }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "mm")
            color: root.textColor
            font.pixelSize: Theme.clockFontSize
            font.bold: true
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // Hover opens the calendar (after a short pause), click pins it.
        onContainsMouseChanged: PanelState.iconHovered("calendar", root.screenName, root.centreY(), "calendar", containsMouse, false)
        onClicked: PanelState.toggle("calendar", root.screenName, root.centreY(), "calendar")
    }

    // Same as BarButton: our centre in window coordinates, and registering
    // ourselves so that `qs ipc call panel toggle calendar` opens beside the clock.
    function centreY(): real {
        return mapToItem(null, 0, height / 2).y;
    }
    Component.onCompleted: PanelState.registerButton(screenName, "calendar", root)
}
