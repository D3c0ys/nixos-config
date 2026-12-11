// DrawerShape — the background of anything that slides out of the bar: a
// rectangle whose two right-hand corners flow into the bar with concave curves,
// and whose left-hand corners are rounded (convex). Drawn as ONE path, so the
// drawer and its joints can never show a seam or drift apart while animating.
// Depends on: config/Theme.qml.
// Used by:    components/Drawer.qml.
//
//        ↓ bar edge (x = width)
//   ─────╮│         concave joint: arc of radius r, ends flush with the bar
//  ╭─────┘│  ← y = r (top of the body)
//  │ body  │
//  ╰─────┐│  ← y = height - r
//   ─────╯│
//
// The body spans y ∈ [r, height - r]; the joints stick out r above and below.
// Put this item's right edge against the bar and size its height = body + 2r.
// For a drawer on the LEFT side of the screen, set `mirrored: true`: the same
// shape is flipped horizontally, so the joints face the left frame edge.
//
// As the drawer narrows (width < 2r during the open/close animation) the arcs'
// horizontal radius shrinks with it (`rx`), so the whole thing collapses
// smoothly into the bar instead of leaving corner stubs behind.
import QtQuick
import QtQuick.Shapes
import qs.config

Shape {
    id: root

    property color color: Theme.bg
    property bool mirrored: false   // true = attached to the left edge instead of the right

    // A Scale of -1 around the centre flips the drawing left↔right. Only the
    // drawing is flipped; this item's position and size stay the same.
    transform: Scale {
        xScale: root.mirrored ? -1 : 1
        origin.x: root.width / 2
    }
    readonly property real r: Theme.cornerRadius                 // vertical radius, fixed
    readonly property real rx: Math.min(r, width / 2)            // horizontal radius, shrinks

    // How far the shape reaches PAST its attached edge, into the frame. The
    // frame and the drawer are separate shapes, and each softens
    // (anti-aliases) its own edge; if both edges sat on the same line, the
    // partly see-through pixels there would show a hairline of the desktop.
    // Reaching into the solid frame moves our soft edge to where it's
    // black-on-black (invisible), and at the real join we're fully solid.
    // The visible outline, curves included, is unchanged.
    readonly property real overlap: Theme.seamOverlap

    preferredRendererType: Shape.CurveRenderer   // GPU anti-aliased curves

    ShapePath {
        fillColor: root.color
        strokeColor: "transparent"

        // Screen coordinates: y grows downward, so "clockwise" is as you'd see it.
        // Start inside the frame, step back to the attached edge, then trace
        // the visible outline.
        startX: root.width + root.overlap
        startY: 0
        PathLine {
            x: root.width
            y: 0
        }

        // Top concave joint: from the bar edge, curve down-left onto the body's top.
        PathArc {
            x: root.width - root.rx
            y: root.r
            radiusX: root.rx
            radiusY: root.r
            direction: PathArc.Clockwise
        }
        // Top edge, then the rounded top-left corner.
        PathLine {
            x: root.rx
            y: root.r
        }
        PathArc {
            x: 0
            y: root.r * 2
            radiusX: root.rx
            radiusY: root.r
            direction: PathArc.Counterclockwise
        }
        // Left edge, then the rounded bottom-left corner.
        PathLine {
            x: 0
            y: root.height - root.r * 2
        }
        PathArc {
            x: root.rx
            y: root.height - root.r
            radiusX: root.rx
            radiusY: root.r
            direction: PathArc.Counterclockwise
        }
        // Bottom edge, then the bottom concave joint back onto the bar edge.
        PathLine {
            x: root.width - root.rx
            y: root.height - root.r
        }
        PathArc {
            x: root.width
            y: root.height
            radiusX: root.rx
            radiusY: root.r
            direction: PathArc.Clockwise
        }
        // Back out into the frame; the path then closes itself along
        // x = width + overlap, inside the frame, back to the start.
        PathLine {
            x: root.width + root.overlap
            y: root.height
        }
    }
}
