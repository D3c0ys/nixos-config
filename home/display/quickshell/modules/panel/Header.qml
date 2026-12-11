// Header — big time (HH:MM:SS) and the full date ("Saturday, 21 November 2026").
// Depends on: config/Theme.qml, components/StyledText.qml.
// Used by:    modules/panel/Dashboard.qml, modules/panel/CalendarPage.qml.
//
// The per-second clock only exists while a page showing it is loaded, i.e.
// while the panel is open, so it never ticks in the background.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

ColumnLayout {
    spacing: 0

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    StyledText {
        text: Qt.formatDateTime(clock.date, "HH:mm:ss")
        font.pixelSize: Theme.headerTimeSize
        font.bold: true
    }
    StyledText {
        text: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
        font.pixelSize: Theme.headerDateSize
        color: Theme.fgDim
    }
}
