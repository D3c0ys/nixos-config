// NotificationToasts — new notifications slide DOWN out of the top edge of the
// frame, centred, in the same concave-corner style as the panels, while no panel is open.
// Each one hides itself after 5 s (hovering it holds the timer); up to 3 are
// shown at once, newest on top. Do Not Disturb suppresses them entirely.
// Clicking a toast takes you to the app that sent it (Notifs.activate).
// Depends on: config/Theme.qml, services/[Notifs, PanelState, Niri].qml,
//             components/[Drawer, IconButton, StyledText, Icons].qml.
// Used by:    modules/Drawers.qml (top edge, centred in the frame, part of the input mask).
//
// Why one drawer holding several toasts (instead of one drawer per toast):
// stacked drawers would each have concave joints poking into their
// neighbours. One drawer that grows and shrinks downward stays seamless.
//
// Notification data is COPIED into a ListModel when it arrives. Two reasons:
//   - transient notifications aren't kept by Notifs, so the original object
//     may be gone a moment later;
//   - a ListModel keeps each row's delegate alive when other rows are added
//     or removed, so every toast keeps its own running timer. (With a plain
//     JS array as the model, every change would rebuild all delegates and
//     restart all timers.)
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.config
import qs.services
import qs.components

Drawer {
    id: root

    required property string screenName

    // Only the focused monitor shows toasts.
    readonly property bool isFocusedScreen: Niri.focusedOutput === "" || Niri.focusedOutput === screenName

    // True while the drawer slides closed after the last toast left; the last
    // toast stays in the model until then, so it doesn't vanish mid-animation.
    property bool hiding: false
    property int nextUid: 0

    // uid → the live Notification object, for its "default" action on click.
    // A ListModel can only hold plain values, so the object lives here. If the
    // notification is closed meanwhile, the entry turns into null by itself.
    property var refs: ({})

    edge: "top"
    bodyWidth: Theme.toastWidth
    open: toasts.count > 0 && !hiding && !PanelState.open
    openHeight: column.implicitHeight + Theme.cardPadding * 2

    // Fully closed: now it's safe to drop the remaining toast(s).
    onClosed: {
        hiding = false;
        toasts.clear();
        refs = {};
    }

    ListModel {
        id: toasts
    }

    function add(notification: Notification): void {
        hiding = false;
        const uid = nextUid++;
        refs[uid] = notification;
        toasts.insert(0, {
            uid: uid,
            appName: notification.appName || "Notification",
            desktopEntry: notification.desktopEntry,
            summary: notification.summary,
            body: notification.body,
            critical: notification.urgency === NotificationUrgency.Critical
        });
        while (toasts.count > Theme.maxToasts) {
            delete refs[toasts.get(toasts.count - 1).uid];
            toasts.remove(toasts.count - 1);
        }
    }

    function removeToast(uid: int): void {
        for (let i = 0; i < toasts.count; i++) {
            if (toasts.get(i).uid !== uid)
                continue;
            if (toasts.count === 1) {
                hiding = true;          // last one: close first, clear in onClosed
            } else {
                delete refs[uid];
                toasts.remove(i);
            }
            return;
        }
    }

    // `Connections` listens to signals of another object, here the Notifs
    // service's `received`, emitted once per new notification.
    Connections {
        target: Notifs
        function onReceived(notification) {
            if (Notifs.dnd || PanelState.open || !root.isFocusedScreen)
                return;
            root.add(notification);
        }
    }

    // Opening any panel clears the toasts: they're in the dashboard anyway.
    Connections {
        target: PanelState
        function onOpenChanged() {
            if (PanelState.open && toasts.count > 0)
                root.hiding = true;
        }
    }

    ColumnLayout {
        id: column
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            margins: Theme.cardPadding
        }
        spacing: Theme.spacing / 2

        Repeater {
            model: toasts

            // One toast. Model roles (uid, appName, ...) are available as
            // required properties of the delegate.
            Rectangle {
                id: toast

                required property int uid
                required property string appName
                required property string desktopEntry
                required property string summary
                required property string body
                required property bool critical

                Layout.fillWidth: true
                implicitHeight: content.implicitHeight + Theme.cardPadding
                radius: Theme.cornerRadius / 2
                color: Theme.surface
                border.width: critical ? 1 : 0
                border.color: Theme.danger

                // Fade in when created.
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity {
                    NumberAnimation {
                        duration: Theme.animDuration
                        easing.type: Theme.animEasing
                    }
                }

                // Hover holds the timer: `running` turns false while hovered,
                // and a Timer that starts running again counts from zero.
                HoverHandler {
                    id: hover
                }
                Timer {
                    interval: Theme.toastTimeout
                    running: !hover.hovered && root.open
                    onTriggered: root.removeToast(toast.uid)
                }

                // Click anywhere on the toast → go to the app that sent it, and
                // drop the toast. Buttons inside take their own clicks.
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Notifs.activate(root.refs[toast.uid] ?? null, toast.appName, toast.desktopEntry);
                        root.removeToast(toast.uid);
                    }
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
                            text: toast.appName
                            color: Theme.fgDim
                            font.pixelSize: Theme.smallFontSize
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: toast.summary
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: toast.body
                            textFormat: Text.StyledText
                            wrapMode: Text.Wrap
                            maximumLineCount: Theme.toastBodyLines
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        Layout.alignment: Qt.AlignTop
                        icon: Icons.close
                        color: Theme.fgDim
                        hoverColor: Theme.danger
                        onClicked: root.removeToast(toast.uid)
                    }
                }
            }
        }
    }
}
