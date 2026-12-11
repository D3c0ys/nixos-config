// CalendarPage — the calendar panel (opened by clicking the bar's clock):
// big time + date, and the month calendar.
// Depends on: config/Theme.qml, modules/panel/[Header, Calendar].qml.
// Used by:    modules/panel/Panel.qml ("calendar" page).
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
}
