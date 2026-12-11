// Notifs — THE notification daemon (spec §8: mako/swaync are not running).
// Keeps the list of notifications, Do Not Disturb, dismiss / clear all, and
// "activate" (what happens when you click a notification).
// Depends on: services/[Niri, PanelState].qml (it registers
//             org.freedesktop.Notifications on D-Bus itself).
// Used by:    shell.qml (started at launch), modules/panel/Notifications.qml,
//             modules/popups/NotificationToasts.qml (via the `received` signal).
//
// Apps send notifications over D-Bus; NotificationServer receives them and
// emits `notification`. A notification is kept only if we set `tracked = true`;
// it leaves `trackedNotifications` by itself when dismissed, expired, or
// closed by the app, so every list bound to it updates automatically.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.services

Singleton {
    id: root

    // Do Not Disturb: notifications are still stored, but toasts stay hidden.
    property bool dnd: false

    // Newest first. `.values` is oldest first, so copy and reverse it.
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length

    // Emitted for every new notification (toasts listen to this in milestone 6).
    signal received(Notification notification)

    function dismiss(notification: Notification): void {
        notification.dismiss();
    }

    // Clicking a notification takes you to whatever sent it:
    //   1. if the app attached a "default" action (the standard name for "the
    //      notification itself was clicked"), invoke it, e.g. Discord opens
    //      the chat the message came from;
    //   2. focus the app's window through niri. On Wayland an app usually
    //      can't raise its own window, so the shell does it.
    // `notification` may be null (a toast whose notification is already gone);
    // then only the window is focused, using the copied names.
    function activate(notification: var, appName: string, desktopEntry: string): void {
        // Only while the server still holds it: invoking an action on a
        // notification that was already closed just logs an error. (Invoking
        // also dismisses it, unless the app marked it "resident".)
        if (notification && server.trackedNotifications.values.includes(notification)) {
            const action = notification.actions.find(a => a.identifier === "default");
            if (action)
                action.invoke();
        }
        Niri.focusApp([desktopEntry, appName]);
        PanelState.close();
    }

    function clearAll(): void {
        // Copy first: each dismiss() shrinks the list we'd be iterating.
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
    }

    NotificationServer {
        id: server

        // Re-show current notifications after a config reload (saving a .qml file).
        keepOnReload: true

        // What we tell apps we can display. Bodies may use simple markup (<b>, <i>).
        bodySupported: true
        bodyMarkupSupported: true
        // Needed for apps to send the "default" action used by activate().
        actionsSupported: true
        imageSupported: false
        persistenceSupported: true

        onNotification: notification => {
            // Transient notifications (e.g. volume changes) aren't kept in the list.
            notification.tracked = !notification.transient;
            root.received(notification);
        }
    }
}
