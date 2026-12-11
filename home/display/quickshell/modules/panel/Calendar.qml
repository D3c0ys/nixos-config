// Calendar — a month grid, Sunday first. Prev/next month buttons and a
// "Today" button; today is highlighted, days of other months are dimmed.
// Depends on: config/Theme.qml, components/[Card, IconButton, StyledText, Icons].qml.
// Used by:    modules/panel/Dashboard.qml.
//
// The grid is always 6 weeks × 7 days = 42 cells, starting on the Sunday on or
// before the 1st, so every month fits and the card never changes height.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.components

Card {
    id: root

    // Ticks once an hour; enough to move the "today" highlight past midnight
    // (within the hour), and it only exists while the panel is open.
    SystemClock {
        id: clock
        precision: SystemClock.Hours
    }
    readonly property date today: clock.date

    // The month being shown. Plain ints, so prev/next is just arithmetic.
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()     // 0 = January

    readonly property bool showingToday: viewYear === today.getFullYear() && viewMonth === today.getMonth()

    function shift(months: int): void {
        // new Date() normalises overflow: month 12 → January of the next year.
        const d = new Date(viewYear, viewMonth + months, 1);
        viewYear = d.getFullYear();
        viewMonth = d.getMonth();
    }
    function goToday(): void {
        viewYear = today.getFullYear();
        viewMonth = today.getMonth();
    }

    // The 42 dates shown, as Date objects.
    readonly property var cells: {
        const first = new Date(viewYear, viewMonth, 1);
        const start = new Date(viewYear, viewMonth, 1 - first.getDay());  // back to Sunday
        const days = [];
        for (let i = 0; i < 42; i++)
            days.push(new Date(start.getFullYear(), start.getMonth(), start.getDate() + i));
        return days;
    }

    implicitHeight: layout.implicitHeight + Theme.cardPadding * 2

    ColumnLayout {
        id: layout
        anchors {
            fill: parent
            margins: Theme.cardPadding
        }
        spacing: Theme.spacing / 2

        // ── Month name, Today, ‹ › ──
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing

            StyledText {
                Layout.fillWidth: true
                text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
                font.bold: true
            }
            StyledText {
                text: "Today"
                color: todayMouse.containsMouse ? Theme.accent : Theme.fgDim
                // Faded out (and not clickable) when already on this month.
                opacity: root.showingToday ? 0 : 1
                MouseArea {
                    id: todayMouse
                    anchors.fill: parent
                    enabled: !root.showingToday
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToday()
                }
            }
            IconButton {
                icon: Icons.chevronLeft
                onClicked: root.shift(-1)
            }
            IconButton {
                icon: Icons.chevronRight
                onClicked: root.shift(1)
            }
        }

        // ── Weekday names + days ──
        GridLayout {
            Layout.fillWidth: true
            columns: 7
            rowSpacing: 0
            columnSpacing: 0

            Repeater {
                model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                StyledText {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.calendarCellHeight
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: Theme.fgDim
                    font.pixelSize: Theme.smallFontSize
                }
            }

            Repeater {
                model: root.cells
                Item {
                    id: cell
                    required property var modelData
                    readonly property bool inMonth: modelData.getMonth() === root.viewMonth
                    readonly property bool isToday: modelData.toDateString() === root.today.toDateString()

                    Layout.fillWidth: true
                    Layout.preferredHeight: Theme.calendarCellHeight

                    // Today: a filled circle behind the number.
                    Rectangle {
                        anchors.centerIn: parent
                        width: Theme.calendarCellHeight - 4
                        height: width
                        radius: width / 2
                        color: Theme.accent
                        visible: cell.isToday
                    }
                    StyledText {
                        anchors.centerIn: parent
                        text: cell.modelData.getDate()
                        color: cell.isToday ? Theme.bg : cell.inMonth ? Theme.fg : Theme.fgDim
                        font.bold: cell.isToday
                    }
                }
            }
        }
    }
}
