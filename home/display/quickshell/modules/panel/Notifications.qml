// Notifications — the notification history, newest first. Each item shows the
// app name, summary and body (max 3 lines) with its own dismiss button.
// Clicking one takes you to the app that sent it (Notifs.activate).
// Header: count, Do Not Disturb toggle, Clear all. "No notifications" when empty.
// Depends on: config/Theme.qml, services/Notifs.qml,
//             components/[Card, Glyph, IconButton, StyledText, Toggle, Icons].qml.
// Used by:    modules/panel/Dashboard.qml.
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.config
import qs.services
import qs.components

Card {
    id: root

    implicitHeight: layout.implicitHeight + Theme.cardPadding * 2

    ColumnLayout {
        id: layout
        anchors {
            fill: parent
            margins: Theme.cardPadding
        }
        spacing: Theme.spacing / 2

        // ── Header ──
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing

            StyledText {
                Layout.fillWidth: true
                text: Notifs.count > 0 ? `Notifications (${Notifs.count})` : "Notifications"
                font.bold: true
            }
            Glyph {
                text: Notifs.dnd ? Icons.bellOff : Icons.bell
                color: Notifs.dnd ? Theme.warn : Theme.fgDim
            }
            Toggle {
                checked: Notifs.dnd
                onToggled: value => Notifs.dnd = value
            }
            IconButton {
                visible: Notifs.count > 0
                icon: Icons.clearAll
                onClicked: Notifs.clearAll()
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: Notifs.dnd
            text: "Do not disturb is on"
            color: Theme.warn
            font.pixelSize: Theme.smallFontSize
        }

        // ── Empty state ──
        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacing
            Layout.bottomMargin: Theme.spacing
            visible: Notifs.count === 0
            horizontalAlignment: Text.AlignHCenter
            text: "No notifications"
            color: Theme.fgDim
        }

        // ── The list ──
        Repeater {
            model: Notifs.list

            Rectangle {
                id: item
                required property var modelData   // a Notification

                Layout.fillWidth: true
                implicitHeight: content.implicitHeight + Theme.cardPadding
                radius: Theme.cornerRadius / 2
                color: clickArea.containsMouse ? Theme.surface : Theme.bg
                // Critical notifications get a red edge.
                border.width: modelData.urgency === NotificationUrgency.Critical ? 1 : 0
                border.color: Theme.danger

                // Click → go to the app that sent it (see Notifs.activate).
                // Declared before the content, so the × button above still
                // gets its own clicks.
                MouseArea {
                    id: clickArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notifs.activate(item.modelData, item.modelData.appName, item.modelData.desktopEntry)
                }

                RowLayout {
                    id: content
                    anchors {
                        fill: parent
                        margins: Theme.cardPadding / 2
                    }
                    spacing: Theme.spacing / 2

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.appName || "Notification"
                            color: Theme.fgDim
                            font.pixelSize: Theme.smallFontSize
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: item.modelData.summary
                            font.bold: true
                            wrapMode: Text.Wrap
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: item.modelData.body
                            // StyledText format understands the simple markup
                            // apps use (<b>, <i>, <br>) without running anything.
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: Theme.notifBodyLines
                            elide: Text.ElideRight
                            color: Theme.fg
                        }
                    }

                    IconButton {
                        Layout.alignment: Qt.AlignTop
                        icon: Icons.close
                        color: Theme.fgDim
                        hoverColor: Theme.danger
                        onClicked: Notifs.dismiss(item.modelData)
                    }
                }
            }
        }
    }
}
