// Drawers — one full-screen transparent window holding everything visible:
// the frame around the desktop, the bar content, the slide-out panel (right),
// the power drawer (left), the notification toasts (top), and along the bottom
// the app launcher, the wallpaper picker and the volume/brightness/mic OSD.
// Depends on: config/Theme.qml, services/PanelState.qml, modules/Frame.qml,
//             modules/bar/Bar.qml, modules/panel/[Panel, PowerDrawer, LauncherDrawer, WallpaperDrawer].qml,
//             modules/popups/[NotificationToasts, OsdPopup].qml.
// Used by:    shell.qml (one per screen).
//
// Why one big window: the frame, bar and panel must look like one surface and animate
// into each other. Two separate layer-shell windows always show a seam and
// can't draw across each other, so everything lives here instead.
//
// A full-screen window would normally swallow every click. The `mask` fixes
// that: only the areas inside the Region receive input, and everything else
// falls through to the windows underneath.
//
// The panel closes when (spec §3.2):
//   1. its bar button is clicked again   → BarButton calls PanelState.toggle
//   2. Escape is pressed                 → `Keys.onEscapePressed` below
//   3. you click anywhere outside it     → the `backdrop` MouseArea below
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.modules.bar
import qs.modules.panel
import qs.modules.popups

PanelWindow {
    id: root

    readonly property bool panelOpen: PanelState.isOpenOn(screen?.name ?? "")

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // Ignore = don't reserve space AND don't be pushed by other reservations
    // (Exclusion.qml's included), so this window covers the whole screen.
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    WlrLayershell.namespace: "qs-drawers"
    WlrLayershell.layer: WlrLayer.Top
    // Keyboard focus only while a panel is open, so Escape can reach us.
    //   Exclusive = take the keyboard right away. Used for the launcher and the
    //               wallpaper picker: they're opened by a key and you type /
    //               use arrows immediately, without clicking first.
    //   OnDemand  = niri gives us focus when you click on this window (e.g. the
    //               bar button that opened the panel).
    //   None      = never steal your typing.
    readonly property bool wantsKeyboard: panelOpen && ["launcher", "wallpaper"].includes(PanelState.page)
    WlrLayershell.keyboardFocus: wantsKeyboard ? WlrKeyboardFocus.Exclusive
                               : panelOpen ? WlrKeyboardFocus.OnDemand
                               : WlrKeyboardFocus.None

    // Input mask = bar ∪ panel (∪ whole screen while open, for click-outside).
    // A Region follows its `item`'s geometry, so as the panel's width animates
    // the clickable area follows it automatically; a hidden/zero-size item adds
    // nothing. Child Regions are combined with the parent (Intersection.Combine,
    // the default, is a union).
    // The thin top/bottom/left edges of the frame are left out on purpose: no
    // windows live there anyway, and leaving them click-through keeps niri's
    // screen-edge features (like the top-left hot corner) working.
    mask: Region {
        item: bar

        Region {
            item: panel
        }
        Region {
            item: powerDrawer
        }
        Region {
            item: toasts
        }
        Region {
            item: osd
        }
        Region {
            item: launcher
        }
        Region {
            item: wallpaperPicker
        }
        Region {
            // `null` = an empty region: the backdrop only catches clicks while open.
            item: root.panelOpen ? backdrop : null
        }
    }

    // Items are drawn in the order they're declared: backdrop (invisible) and
    // frame at the bottom, then the bar content and the panel on top.

    // Click-outside-to-close. Full-screen, invisible, and only in the mask while
    // the panel is open; the bar and panel sit above it and get their own clicks.
    // While open, that first outside click is used to close the panel; it does
    // not also reach the window underneath.
    MouseArea {
        id: backdrop
        anchors.fill: parent
        enabled: root.panelOpen
        onClicked: PanelState.close()
    }

    Frame {
        id: frame
        anchors.fill: parent
    }

    Bar {
        id: bar
        screenName: root.screen?.name ?? ""
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
        }
    }

    Panel {
        id: panel
        screenName: root.screen?.name ?? ""
        anchors.right: bar.left
        // The joints must meet the bar where its edge is straight, i.e. below
        // the frame's rounded top-right corner and above the bottom-right one.
        // (Panel sets its own `y` from the clicked button, within these limits.)
        minY: frame.innerTop + Theme.cornerRadius
        maxY: frame.innerBottom - Theme.cornerRadius
    }

    // Power menu: grows out of the thin LEFT edge, centred vertically.
    PowerDrawer {
        id: powerDrawer
        screenName: root.screen?.name ?? ""
        x: frame.innerLeft
        anchors.verticalCenter: parent.verticalCenter
    }

    // Notification toasts: grow DOWN out of the thin top edge, centred, while no panel is open.
    NotificationToasts {
        id: toasts
        screenName: root.screen?.name ?? ""
        x: (frame.innerLeft + frame.innerRight - width) / 2
        anchors.top: parent.top
        anchors.topMargin: Theme.frameWidth
    }

    // App launcher and wallpaper picker: grow UP out of the thin bottom edge,
    // centred. (Only one panel is ever open, so they never overlap the OSD,
    // which stays hidden while a panel is open.)
    LauncherDrawer {
        id: launcher
        screenName: root.screen?.name ?? ""
        x: (frame.innerLeft + frame.innerRight - width) / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.frameWidth
    }
    WallpaperDrawer {
        id: wallpaperPicker
        screenName: root.screen?.name ?? ""
        x: (frame.innerLeft + frame.innerRight - width) / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.frameWidth
    }

    // OSD: grows UP out of the thin bottom edge, centred in the frame.
    OsdPopup {
        id: osd
        screenName: root.screen?.name ?? ""
        x: (frame.innerLeft + frame.innerRight - width) / 2
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.frameWidth
    }

    // Escape handling. Key events go to the item with active focus; `focus: true`
    // makes this Item that item whenever the window has keyboard focus.
    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: PanelState.close()
    }
}
