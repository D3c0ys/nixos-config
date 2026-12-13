// shell.qml — entry point. Quickshell loads this (from the Nix store copy; see ../quickshell.nix).
// Depends on: modules/Exclusion.qml, modules/Drawers.qml, modules/lock/LockScreen.qml,
//             services/[Notifs, Apps, Wallpaper, PowerMode].qml.
// Used by:    quickshell itself (`qs` / the systemd service).
//
// GOTCHA for every file: Quickshell finds `import qs.xxx` lines with a simple
// scanner that stops at the first line containing a curly brace, even inside a
// comment. So never write a curly brace in a header comment above the imports,
// or the imports below it are missed ("module qs.xxx is not installed").
//
// Per screen we create:
//   4 × Exclusion — invisible strips that reserve the frame's thickness on each
//                   edge, so niri tiles windows inside the frame;
//   Drawers       — full-screen, transparent, draws the frame + bar + panel.
//
// `Variants` makes one copy of its child per item in `model`. With
// Quickshell.screens as the model, a monitor being plugged in or out
// creates or destroys that screen's copy automatically. Each copy gets its
// screen as `modelData` (the `required property` makes that explicit).
import QtQuick
import Quickshell
import qs.modules
import qs.modules.lock
import qs.services

ShellRoot {
    // Singletons are created lazily, on first use. Some must start right away,
    // so touch them here (reading any property creates them):
    //   Notifs    — the notification daemon has to be running from the start;
    //   Apps      — reading the .desktop files takes a moment, so the list is
    //               ready by the time you first press Mod+D;
    //   Wallpaper — loads the wallpaper list ahead of the first Mod+Shift+W;
    //   PowerMode — applies the saved power mode, and in Adaptive mode follows
    //               the charger even while no panel is open.
    Component.onCompleted: {
        Notifs.count;
        Apps.all;
        Wallpaper.list;
        PowerMode.mode;
    }

    // The session lock (services/Lock.qml decides when). Creating it also
    // starts Lock, which re-locks at once if the shell restarted while locked.
    LockScreen {}

    Variants {
        model: Quickshell.screens

        // Scope = a non-visual container, used just to group the two windows.
        Scope {
            id: perScreen
            required property ShellScreen modelData

            // One reserved strip per edge (a surface can only reserve one edge).
            // A Repeater can't hold windows, so this is a nested Variants instead.
            Variants {
                model: ["top", "bottom", "left", "right"]

                Exclusion {
                    required property string modelData
                    edge: modelData
                    screen: perScreen.modelData
                }
            }

            Drawers {
                screen: perScreen.modelData
            }
        }
    }
}
