// PowerDrawer — a narrow drawer that slides out of the LEFT edge of the frame,
// centred vertically, with the power actions stacked top to bottom.
// Opened by the bar's power button (page "power").
// Depends on: config/Theme.qml, services/PanelState.qml, components/Drawer.qml,
//             modules/panel/PowerMenu.qml.
// Used by:    modules/Drawers.qml (x = the frame's inner left edge, part of the input mask).
import QtQuick
import qs.config
import qs.services
import qs.components

Drawer {
    id: root

    required property string screenName

    edge: "left"
    openWidth: Theme.powerDrawerWidth
    open: PanelState.isOpenOn(screenName) && PanelState.page === "power"
    // Fully closed → let a panel that was waiting for us open now.
    onClosed: PanelState.drawerClosed()

    // The mouse over this panel keeps it open when it was opened by hover.
    HoverHandler {
        onHoveredChanged: PanelState.setHovered("panel:" + root.screenName, hovered)
    }
    bodyHeight: menu.implicitHeight + Theme.cardPadding * 2

    Loader {
        id: menu
        anchors {
            fill: parent
            margins: Theme.cardPadding
        }
        // Same idea as Panel: the menu only exists while open or animating.
        active: root.open || root.visible
        sourceComponent: PowerMenu {
            vertical: true
        }
    }
}
