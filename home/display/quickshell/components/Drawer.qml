// Drawer — the slide-out mechanics shared by everything that grows out of the
// frame: size animation, the seamless background shape, clipping, and a
// click-catcher. Put your content inside it as children.
// Depends on: config/Theme.qml, components/DrawerShape.qml.
// Used by:    modules/panel/Panel.qml (right, out of the bar),
//             modules/panel/PowerDrawer.qml (left, out of the thin left edge),
//             modules/popups/NotificationToasts.qml (top, out of the thin top edge),
//             modules/popups/OsdPopup.qml (bottom, out of the thin bottom edge).
//
// Edges and sizes:
//   "right" / "left": grows sideways. Set `openWidth` (how far it slides out)
//                     and `bodyHeight`; the item is bodyHeight + 2·cornerRadius
//                     tall, the extra being the concave joints above and below.
//   "top" / "bottom": grows down / up. Set `openHeight` and `bodyWidth`; the
//                     joints are left and right of the body instead.
// Position it so its frame-side edge touches the frame: anchor its right side
// for "right", set its x for "left", anchor its top for "top", its bottom for
// "bottom".
//
// How the slide works:
//   - The size along the growth axis goes 0 → open size when `open` becomes
//     true; a `Behavior` turns that jump into a 220 ms animation both ways.
//   - DrawerShape is drawn at the current size, so it grows out of the edge,
//     concave joints included.
//   - The content always has its FULL open size and is pinned to the frame
//     edge, inside a clipping Item: as the drawer grows, the content is
//     uncovered from the edge instead of being squeezed and re-laid-out.
import QtQuick
import qs.config

Item {
    id: root

    property bool open: false
    property string edge: "right"      // frame edge it grows out of: "right" | "left" | "top" | "bottom"

    // Sideways drawers ("right" / "left"):
    property real openWidth: Theme.panelWidth
    property real bodyHeight: 0        // visible body height (joints excluded)

    // Up/down drawers ("top" / "bottom"):
    property real openHeight: 0
    property real bodyWidth: 0         // visible body width (joints excluded)

    readonly property bool vertical: edge === "top" || edge === "bottom"
    readonly property real r: Theme.cornerRadius

    // `default` = children written inside a Drawer { ... } land in `body`.
    default property alias content: body.data

    // Emitted once the close animation has fully finished (size reached 0).
    signal closed

    width: vertical ? bodyWidth + r * 2 : (open ? openWidth : 0)
    height: vertical ? (open ? openHeight : 0) : bodyHeight + r * 2

    // Fully closed → not drawn at all, so a closed drawer costs nothing.
    visible: vertical ? height > 0 : width > 0
    onVisibleChanged: if (!visible) closed()

    // The growth axis always animates (that's the slide). The other axis only
    // animates while visible (e.g. a page switch); while closed it's applied
    // instantly, ready for the next opening.
    Behavior on width {
        enabled: !root.vertical || root.visible
        NumberAnimation {
            duration: Theme.animDuration
            easing.type: Theme.animEasing
        }
    }
    Behavior on height {
        enabled: root.vertical || root.visible
        NumberAnimation {
            duration: Theme.animDuration
            easing.type: Theme.animEasing
        }
    }

    // Click-catcher behind the content. Without it, a click on an empty part
    // of the drawer (padding, text, a slightly missed button) would fall
    // through to the full-screen "click outside to close" area underneath and
    // close the drawer. Buttons inside sit above this and still get their clicks.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    // The shape is designed for a drawer attached on its right. For "left" it's
    // mirrored. For "bottom" / "top" it's built with width/height swapped and
    // turned 90° clockwise / anticlockwise around its centre, so its attached
    // side faces down / up and the joints end up left and right. (A rotated w×h
    // item occupies h×w.)
    DrawerShape {
        anchors.centerIn: parent
        // By default a centred item is snapped to whole pixels. For the rotated
        // (top/bottom) shape, an odd drawer height makes that snap shift it by
        // half a pixel, which shows as a thin gap between the drawer and the
        // frame edge. The rotation already lands it exactly; don't snap.
        anchors.alignWhenCentered: false
        width: root.vertical ? root.height : root.width
        height: root.vertical ? root.width : root.height
        rotation: root.edge === "bottom" ? 90 : root.edge === "top" ? -90 : 0
        mirrored: root.edge === "left"
    }

    // (No seam between drawer and frame: DrawerShape reaches a little into the
    // frame, see its `overlap`.)

    // The body area (between the two joints), clipping the content to it.
    Item {
        anchors {
            fill: parent
            topMargin: root.vertical ? 0 : root.r
            bottomMargin: root.vertical ? 0 : root.r
            leftMargin: root.vertical ? root.r : 0
            rightMargin: root.vertical ? root.r : 0
        }
        clip: true

        Item {
            id: body
            width: root.vertical ? parent.width : root.openWidth
            height: root.vertical ? root.openHeight : parent.height
            // Pinned to the frame edge; `undefined` clears an anchor.
            anchors.right: root.edge === "right" ? parent.right : undefined
            anchors.left: root.edge === "left" ? parent.left : undefined
            anchors.bottom: root.edge === "bottom" ? parent.bottom : undefined
            anchors.top: root.edge === "top" ? parent.top : undefined
        }
    }
}
