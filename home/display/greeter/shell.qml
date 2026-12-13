// shell.qml — the login screen (greetd greeter). Entry point.
// Depends on: modules/greeter/GreeterWindow.qml.
// Used by:    hosts/alephnull/greeter.nix (niri runs `qs -p` on the built copy).
//
// This folder is NOT the full config: at build time greeter.nix copies it
// into the Nix store together with ../quickshell/config/Theme.qml, the
// components folder and modules/lock/Shatter.qml, plus the wallpaper as
// wallpaper.png. So the login screen shares the shell's look, and edits here
// need a rebuild (the `greeter` user can't read your home folder).
//
// One window per monitor. The laptop screen is the primary one (keyboard,
// power buttons) when it's on; otherwise the first monitor.
import QtQuick
import Quickshell
import qs.modules.greeter

ShellRoot {
    id: root

    readonly property string primaryName: (Quickshell.screens.find(s => s.name === "eDP-1") ?? Quickshell.screens[0])?.name ?? ""

    Variants {
        model: Quickshell.screens

        GreeterWindow {
            required property ShellScreen modelData
            screen: modelData
            primary: modelData.name === root.primaryName
        }
    }
}
