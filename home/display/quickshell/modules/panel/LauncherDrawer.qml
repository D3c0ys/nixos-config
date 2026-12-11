// LauncherDrawer — the app launcher (Mod+D), sliding UP out of the bottom edge
// of the frame, centred. Type to search; the best match sits right above the
// search field and is selected. ↑/↓ move, Enter launches, Esc closes.
// Depends on: config/Theme.qml, services/[Apps, PanelState].qml,
//             components/[Drawer, Glyph, StyledText, TextField, Icons].qml.
// Used by:    modules/Drawers.qml (bottom edge, centred, part of the input mask).
//
// Keyboard: while the launcher is open, Drawers asks niri for EXCLUSIVE
// keyboard focus, so you can type the moment it opens (no click needed).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Drawer {
    id: root

    required property string screenName

    edge: "bottom"
    bodyWidth: Theme.launcherWidth
    openHeight: content.implicitHeight + Theme.cardPadding * 2
    open: PanelState.isOpenOn(screenName) && PanelState.page === "launcher"
    onClosed: PanelState.drawerClosed()

    // Built when opened, destroyed when closed: every opening starts with an
    // empty search, and nothing runs while it's closed.
    Loader {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: Theme.cardPadding
        }
        active: root.open || root.visible
        sourceComponent: ColumnLayout {
            id: launcher
            spacing: Theme.spacing / 2

            property var results: Apps.search(search.text)

            // Results: index 0 (the best match) at the BOTTOM, next to the
            // search field; `BottomToTop` flips the list's direction.
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(count, Theme.launcherRows) * Theme.launcherRowHeight
                clip: true
                verticalLayoutDirection: ListView.BottomToTop
                model: launcher.results
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: Theme.animDuration

                // The selected row: a subtle box that slides between rows.
                highlight: Rectangle {
                    radius: Theme.cornerRadius / 2
                    color: Theme.surface
                }

                delegate: MouseArea {
                    id: row
                    required property var modelData    // a DesktopEntry
                    required property int index

                    width: ListView.view.width
                    height: Theme.launcherRowHeight
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: list.currentIndex = index
                    onClicked: Apps.launch(modelData)

                    RowLayout {
                        anchors {
                            fill: parent
                            leftMargin: Theme.cardPadding / 2
                            rightMargin: Theme.cardPadding / 2
                        }
                        spacing: Theme.spacing

                        // The app's icon from the icon theme.
                        IconImage {
                            Layout.preferredWidth: Theme.launcherIconSize
                            Layout.preferredHeight: Theme.launcherIconSize
                            source: Apps.icon(row.modelData)
                            asynchronous: true
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                Layout.fillWidth: true
                                text: row.modelData.name
                                color: row.ListView.isCurrentItem ? Theme.accent : Theme.fg
                                elide: Text.ElideRight
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: row.modelData.genericName || row.modelData.comment || ""
                                color: Theme.fgDim
                                font.pixelSize: Theme.smallFontSize
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            StyledText {
                Layout.fillWidth: true
                visible: list.count === 0
                horizontalAlignment: Text.AlignHCenter
                text: "No apps match"
                color: Theme.fgDim
            }

            TextField {
                id: search
                Layout.fillWidth: true
                placeholder: "Search apps…"

                // New text → new results; select the best match again.
                onTextChanged: list.currentIndex = 0
                // The list runs bottom-to-top, so ↑ goes to a HIGHER index.
                onNavigate: delta => {
                    if (list.count > 0)
                        list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex - delta));
                }
                onAccepted: {
                    if (list.count > 0)
                        Apps.launch(launcher.results[list.currentIndex]);
                }
                onCancelled: PanelState.close()

                Component.onCompleted: focusInput()
            }
        }
    }
}
