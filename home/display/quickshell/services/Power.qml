// Power — lock, suspend, log out, reboot, power off.
// Depends on: swaylock, systemctl, niri; services/PanelState.qml.
// Used by:    modules/panel/PowerMenu.qml.
//
// The only place these commands live; widgets call these functions instead of
// running commands themselves. execDetached starts the command and forgets it,
// so it keeps running even if the shell restarts.
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    function lock(): void {
        PanelState.close();   // don't leave the panel open behind the lock screen
        Quickshell.execDetached(["swaylock"]);
    }
    function suspend(): void {
        PanelState.close();
        Quickshell.execDetached(["systemctl", "suspend"]);
    }
    function logout(): void {
        Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
    }
    function reboot(): void {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }
    function poweroff(): void {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }
}
