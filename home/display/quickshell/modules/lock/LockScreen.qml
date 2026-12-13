// LockScreen — the Wayland session lock: while it's locked, niri shows only
// these surfaces (one per monitor) and sends them every key and click.
// Depends on: services/Lock.qml (whether to be locked), modules/lock/LockContent.qml.
// Used by:    shell.qml.
//
// It only follows Lock.locked; services/Lock.qml decides when to lock and
// unlock. If the shell dies while locked, niri keeps the screen locked (the
// protocol requires it), and the restarted shell locks again from saved state.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

WlSessionLock {
    locked: Lock.locked

    WlSessionLockSurface {
        id: surface
        color: Theme.bg   // shows only if a screenshot is missing

        LockContent {
            anchors.fill: parent
            screenName: surface.screen?.name ?? ""
        }
    }
}
