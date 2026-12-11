// Frame — the background of the whole shell: a border around the desktop with
// rounded (concave) inner corners. Thick on the right (the bar), thin elsewhere.
// Depends on: config/Theme.qml.
// Used by:    modules/Drawers.qml (fills the window, drawn underneath the bar content).
//
//   ┌──────────────────────────┐
//   │╭──────────────────────╮  │   outer rectangle = the whole screen
//   ││        (hole)        │ B│   minus a rounded rectangle "hole"
//   │╰──────────────────────╯  │   = one solid shape, no seams
//   └──────────────────────────┘
//
// How: one ShapePath with two closed sub-paths (screen rect + rounded hole) and
// `fillRule: OddEvenFill`. Odd-even means "a point is filled if it's inside an
// odd number of sub-paths": inside the outer rect only → filled (the frame);
// inside both → not filled (the hole, so windows show through).
//
// Battery: a Shape is only re-tessellated when its geometry changes (screen
// resize, theme edit). Otherwise it's a static texture; nothing animates here.
import QtQuick
import QtQuick.Shapes
import qs.config

Shape {
    id: root

    // The hole's edges, exposed so Drawers can line other things up with them.
    readonly property real innerLeft: Theme.frameWidth
    readonly property real innerTop: Theme.frameWidth
    readonly property real innerRight: width - Theme.barWidth
    readonly property real innerBottom: height - Theme.frameWidth

    // CurveRenderer draws curves on the GPU with proper anti-aliasing, so the
    // rounded corners stay smooth at any scale without multisampling.
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: Theme.bg
        strokeColor: "transparent"   // fill only, no outline
        fillRule: ShapePath.OddEvenFill

        // Sub-path 1: the whole screen.
        PathRectangle {
            x: 0
            y: 0
            width: root.width
            height: root.height
        }

        // Sub-path 2: the rounded hole the desktop shows through.
        PathRectangle {
            x: root.innerLeft
            y: root.innerTop
            width: root.innerRight - root.innerLeft
            height: root.innerBottom - root.innerTop
            radius: Theme.cornerRadius
        }
    }
}
