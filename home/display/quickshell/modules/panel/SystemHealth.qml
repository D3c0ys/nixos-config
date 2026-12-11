// SystemHealth — the "System" card: CPU, memory and battery (number + bar) and
// network speed (download/upload numbers + a graph of the last minute).
// Depends on: config/Theme.qml, services/[SystemStats, Battery].qml,
//             components/[Card, Glyph, Graph, Meter, StyledText, Icons].qml.
// Used by:    modules/panel/Dashboard.qml.
//
// SystemStats only samples while this card exists (start/stop below), and the
// card only exists while the dashboard is open, so a closed panel costs nothing.
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Card {
    id: root

    implicitHeight: rows.implicitHeight + Theme.cardPadding * 2

    Component.onCompleted: SystemStats.start()
    Component.onDestruction: SystemStats.stop()

    // Icon · label · bar · value, for CPU, memory and battery.
    component MeterRow: RowLayout {
        property alias icon: glyph.text
        property alias iconColor: glyph.color
        property alias label: labelText.text
        property alias value: meter.value
        property alias valueText: valueLabel.text
        // Which end of the bar is the warning: CPU/memory warn when HIGH,
        // battery when LOW.
        property bool warnWhenLow: false

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.rowHeight
        spacing: Theme.spacing

        Glyph {
            id: glyph
            Layout.preferredWidth: Theme.rowHeight
        }
        StyledText {
            id: labelText
            Layout.preferredWidth: Theme.statLabelWidth
        }
        Meter {
            id: meter
            Layout.fillWidth: true
            // Warning (busy machine / nearly empty battery) → full white;
            // otherwise light grey.
            fillColor: (parent.warnWhenLow ? value <= 0.15 : value > 0.85) ? Theme.danger : Theme.fg
        }
        StyledText {
            id: valueLabel
            Layout.preferredWidth: Theme.statValueWidth
            horizontalAlignment: Text.AlignRight
        }
    }

    ColumnLayout {
        id: rows
        anchors {
            fill: parent
            margins: Theme.cardPadding
        }
        spacing: Theme.spacing / 2

        RowLayout {
            spacing: Theme.spacing / 2
            Glyph {
                text: Icons.health
                color: Theme.fgDim
            }
            StyledText {
                text: "System"
                color: Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }
        }

        MeterRow {
            icon: Icons.cpu
            label: "CPU"
            value: SystemStats.cpu
            valueText: Math.round(SystemStats.cpu * 100) + "%"
        }

        MeterRow {
            icon: Icons.memory
            label: "Memory"
            value: SystemStats.mem
            valueText: Math.round(SystemStats.mem * 100) + "%"
        }
        // Used / total under the memory bar, e.g. "11.2 GB of 31.1 GB".
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.rowHeight + Theme.spacing + Theme.statLabelWidth + Theme.spacing
            Layout.topMargin: -Theme.spacing / 2
            text: SystemStats.formatBytes(SystemStats.memUsed) + " of " + SystemStats.formatBytes(SystemStats.memTotal)
            color: Theme.fgDim
            font.pixelSize: Theme.smallFontSize
        }

        // Battery (hidden on machines without one). UPower pushes changes, so
        // this row needs no sampling of its own.
        MeterRow {
            visible: Battery.available
            icon: Icons.battery(Battery.percent, Battery.charging)
            iconColor: Battery.charging ? Theme.accent : Theme.fg
            label: "Battery"
            value: Battery.percent / 100
            valueText: Battery.percent + "%"
            warnWhenLow: !Battery.charging
        }
        // Charging state / time left under the battery bar.
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: Theme.rowHeight + Theme.spacing + Theme.statLabelWidth + Theme.spacing
            Layout.topMargin: -Theme.spacing / 2
            visible: Battery.available
            text: Battery.statusText
            color: Theme.fgDim
            font.pixelSize: Theme.smallFontSize
            elide: Text.ElideRight
        }

        // ── Network: ↓ download ↑ upload, then the graph ──
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.rowHeight
            spacing: Theme.spacing

            Glyph {
                Layout.preferredWidth: Theme.rowHeight
                text: Icons.traffic
            }
            StyledText {
                Layout.preferredWidth: Theme.statLabelWidth
                text: "Network"
            }
            Item {
                Layout.fillWidth: true
            }
            Glyph {
                text: Icons.down
                color: Theme.accent
            }
            StyledText {
                text: SystemStats.formatRate(SystemStats.rxRate)
                color: Theme.accent
            }
            Glyph {
                text: Icons.up
                color: Theme.fgDim
            }
            StyledText {
                text: SystemStats.formatRate(SystemStats.txRate)
                color: Theme.fgDim
            }
        }

        // Last minute: download filled in white, upload as a grey line.
        Graph {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.graphHeight
            series: SystemStats.rxHistory
            secondary: SystemStats.txHistory
            capacity: SystemStats.historyLength
        }
        StyledText {
            Layout.alignment: Qt.AlignRight
            text: "peak " + SystemStats.formatRate(Math.max.apply(null, [0].concat(SystemStats.rxHistory, SystemStats.txHistory))) + " · last minute"
            color: Theme.fgDim
            font.pixelSize: Theme.smallFontSize
        }
    }
}
