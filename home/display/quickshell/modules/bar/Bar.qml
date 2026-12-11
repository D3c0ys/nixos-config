// Bar — the content of the thick right edge of the frame. Top to bottom:
//   dashboard button · workspaces · (space) · clock · status icons · power
// Depends on: config/Theme.qml, services/PanelState.qml, modules/bar/[BarButton, Workspaces, Clock, StatusIcons].qml.
// Used by:    modules/Drawers.qml (placed over the frame's right edge, part of the input mask).
//
// It draws no background of its own: modules/Frame.qml paints the whole frame
// (this strip included) as one shape, so there's never a seam between them.
//
// Two Columns pinned to the top and bottom edges; the gap between them is the
// "spacer", so it grows or shrinks with the screen height on its own.
import QtQuick
import qs.config
import qs.services
import qs.components

Item {
    id: root

    required property string screenName   // monitor this bar is on

    implicitWidth: Theme.barWidth

    // Click-catcher behind the buttons: a click that just misses an icon lands
    // here and does nothing, instead of closing the open panel.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    // The mouse anywhere on the bar keeps a hover-opened panel open (so moving
    // from an icon into its panel, or along the bar, doesn't close it).
    // A HoverHandler only watches; it doesn't take events from the buttons.
    HoverHandler {
        onHoveredChanged: PanelState.setHovered("bar:" + root.screenName, hovered)
    }

    Column {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: Theme.frameWidth
        }
        spacing: Theme.spacing

        BarButton {
            page: "dashboard"
            screenName: root.screenName
            icon: Icons.nixos
        }

        Workspaces {
            anchors.horizontalCenter: parent.horizontalCenter
            screenName: root.screenName
        }
    }

    Column {
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            bottomMargin: Theme.frameWidth
        }
        spacing: Theme.spacing

        Clock {
            anchors.horizontalCenter: parent.horizontalCenter
            screenName: root.screenName
        }

        StatusIcons {
            anchors.horizontalCenter: parent.horizontalCenter
            screenName: root.screenName
        }

        BarButton {
            page: "power"
            screenName: root.screenName
            icon: Icons.power
            idleColor: Theme.danger
            // The power drawer opens on the far LEFT: pinned even on hover, or it
            // would close before the mouse got there.
            hoverPins: true
        }
    }
}
