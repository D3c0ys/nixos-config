// Theme — every colour, size, radius, font and animation timing in the shell.
// Depends on: nothing.
// Used by:    every visual file (`import qs.config`, then `Theme.bg`, `Theme.barWidth`, ...).
//
// Rule: no other file hard-codes a colour or a size. Change the look here only.
//
// `pragma Singleton` makes this file a single shared object instead of a type
// you instantiate: every `Theme.x` anywhere refers to the same instance, and
// because these are properties, anything bound to them updates when they change
// (save this file while `qs` runs and the whole shell restyles live).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // ── Colours (monochrome) ──
    // Everything is black, greys and white; states are told apart by
    // brightness: dim grey = inactive, light grey = normal, white = active.
    // Warnings use plain white too, the brightest thing on the black frame.
    readonly property color bg: "#000000"        // bar + panel + corners (all one surface)
    readonly property color surface: "#161616"   // cards inside the panel
    readonly property color fg: "#c8c8c8"        // normal text / icons (light grey)
    readonly property color fgDim: "#6b6b6b"     // secondary text, inactive things (grey)
    readonly property color accent: "#ffffff"    // active / highlighted / selected (white)
    readonly property color warn: "#e0e0e0"      // low battery, Do Not Disturb
    readonly property color danger: "#ffffff"    // critical, mic off, "Confirm?"

    // ── Sizes (logical pixels; niri's 1.25 scale is applied on top) ──
    // The frame around the desktop: a thick bar on the right, thin edges elsewhere.
    readonly property int barWidth: 44           // right edge (holds the bar content)
    readonly property int frameWidth: 8          // top, bottom and left edges
    readonly property int panelWidth: 420
    readonly property int cornerRadius: 16       // concave corners (frame + panel) + card radius
    readonly property int seamOverlap: 2         // drawer shapes reach this far into the frame, hiding the anti-aliasing seam
    readonly property int spacing: 12

    // ── Bar items ──
    readonly property int barButtonSize: 36      // height of each clickable bar icon
    readonly property int workspaceDot: 8        // inactive workspace dot (diameter)
    readonly property int workspaceActive: 22    // active workspace: a pill this tall

    // ── Panel controls ──
    readonly property int panelPadding: 16       // space between the panel edge and its cards
    readonly property int cardPadding: 14        // space inside a card
    readonly property int rowHeight: 32          // one row in a card (icon + label + control)
    readonly property int toggleWidth: 40
    readonly property int toggleHeight: 22
    readonly property int toggleKnobInset: 3     // gap around the toggle's knob
    readonly property int sliderTrack: 6         // slider groove thickness
    readonly property int sliderHandle: 16       // slider knob diameter
    readonly property int powerButtonHeight: 64  // the tiles in the power row / column
    readonly property int powerDrawerWidth: 96   // the left power drawer
    readonly property int confirmTimeout: 3000   // ms to confirm reboot/poweroff/logout

    // ── Dashboard ──
    readonly property int headerTimeSize: 40     // big HH:MM:SS
    readonly property int headerDateSize: 14
    readonly property int calendarCellHeight: 30
    readonly property int mediaArtSize: 64       // album art (square)
    readonly property int progressHeight: 4      // media progress bar
    readonly property int notifBodyLines: 3      // max lines of a notification body

    // ── Notification toasts ──
    readonly property int toastWidth: 360
    readonly property int toastTimeout: 5000     // ms before a toast hides itself
    readonly property int maxToasts: 3           // shown at once; older ones drop off
    readonly property int toastBodyLines: 2

    // ── System health card ──
    readonly property int statLabelWidth: 64     // "CPU", "Memory", "Network"
    readonly property int statValueWidth: 44     // "23%"
    readonly property int graphHeight: 56        // network graph

    // ── App launcher (bottom) ──
    readonly property int launcherWidth: 560
    readonly property int launcherRows: 8        // results visible at once (more scroll)
    readonly property int launcherRowHeight: 44
    readonly property int launcherIconSize: 28

    // ── Wallpaper picker (bottom) ──
    readonly property int wallpaperPickerWidth: 1200
    readonly property int wallpaperLargeWidth: 384    // the selected one (16:10)
    readonly property int wallpaperLargeHeight: 240
    readonly property int wallpaperSmallWidth: 192    // the others
    readonly property int wallpaperSmallHeight: 120

    // ── OSD (volume / brightness / mic) ──
    readonly property int osdWidth: 320
    readonly property int osdTimeout: 1500       // ms before it hides itself

    // ── Lock screen ──
    // The one colour in the shell: a wrong password has to read as "wrong"
    // at a glance, and white-on-black can't say that.
    readonly property color lockError: "#e5484d"
    readonly property color lockBox: "#a6000000"       // password box fill (65% black over the blur)
    readonly property int lockBoxWidth: 340
    readonly property int lockBoxHeight: 60
    readonly property int lockBoxRadius: lockBoxHeight / 2   // fully round ends (a pill)
    readonly property int lockDotSize: 10              // one typed character
    readonly property int lockMaxDots: 20              // dots shown at most (longer passwords stop growing)
    readonly property int lockBlur: 64                 // blur strength once a key is pressed (MultiEffect blurMax)
    readonly property int lockMaxAttempts: 3           // wrong passwords before a lockout
    readonly property int lockoutSeconds: 30           // first lockout; each further lockout doubles it
    readonly property int lockIdleTimeout: 15000       // ms without typing before the box hides again
    readonly property int lockRevealDuration: 450      // ms: blur in / box appears / back to the desktop look
    readonly property int lockShakeDuration: 420       // ms: wrong-password shake
    readonly property int lockCrackDuration: 380       // ms: cracks visible before the box breaks
    readonly property int lockShatterDuration: 1300    // ms: shards flying and falling
    readonly property int lockCountdownSize: 56        // the lockout timer digits

    // ── Login screen (the greetd greeter, ../greeter/) ──
    // Uses the lock screen's box, colours and timings above, plus:
    readonly property int greeterClockSize: 96
    readonly property int greeterDateSize: 16
    readonly property int greeterClockLift: 70         // px the clock moves up when the box appears
    readonly property real greeterDim: -0.25           // wallpaper brightness under the blur (-1 … 0)
    readonly property color greeterBox: "#26ffffff"    // frosted pill: shows on dark and light parts of the wallpaper

    // ── Fonts ──
    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "JetBrainsMono Nerd Font"   // Nerd Font glyphs
    readonly property int fontSize: 13
    readonly property int iconSize: 16
    readonly property int clockFontSize: 14
    readonly property int smallFontSize: 11      // secondary lines, tile labels
    readonly property int valueLabelWidth: 40    // right-aligned "75%" next to sliders

    // ── Animation ──
    readonly property int animDuration: 220
    readonly property int hoverOpenDelay: 200    // ms on a bar icon before its panel opens
    readonly property int hoverCloseDelay: 400   // ms away from icon/bar/panel before a hover-opened panel closes
    readonly property int animEasing: Easing.OutCubic
}
