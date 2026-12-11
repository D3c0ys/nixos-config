// PowerMenu — Lock, Suspend, Log out, Reboot, Power off as tiles.
//   horizontal (default): one row, inside a card (currently unused; kept for reuse).
//   vertical: one column, no card, in the left PowerDrawer.
// Log out / Reboot / Power off need a second click: the first turns the tile
// red with "Confirm?"; a second click within 3 s runs it, otherwise it resets.
// Depends on: config/Theme.qml, services/[Power, PanelState].qml,
//             components/[Card, Glyph, StyledText, Icons].qml.
// Used by:    modules/panel/PowerDrawer.qml (column).
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import qs.components

Card {
    id: root

    property bool vertical: false

    // Each action, by key. `run` is a function: tiles call it when activated.
    readonly property var actions: ({
        lock:     { icon: Icons.lock,    label: "Lock",      confirm: false, run: () => Power.lock() },
        suspend:  { icon: Icons.suspend, label: "Suspend",   confirm: false, run: () => Power.suspend() },
        logout:   { icon: Icons.logout,  label: "Log out",   confirm: true,  run: () => Power.logout() },
        reboot:   { icon: Icons.reboot,  label: "Reboot",    confirm: true,  run: () => Power.reboot() },
        poweroff: { icon: Icons.power,   label: "Power off", confirm: true,  run: () => Power.poweroff() }
    })

    // Row order (spec) vs column order (most drastic first, top to bottom).
    readonly property var order: vertical
        ? ["poweroff", "reboot", "suspend", "logout", "lock"]
        : ["lock", "suspend", "logout", "reboot", "poweroff"]

    // In the drawer the drawer itself is the background, so no card colour.
    color: vertical ? "transparent" : Theme.surface
    implicitWidth: tiles.implicitWidth + (vertical ? 0 : Theme.cardPadding)
    implicitHeight: tiles.implicitHeight + (vertical ? 0 : Theme.cardPadding)

    component PowerTile: Rectangle {
        id: tile

        required property var modelData   // one entry of `actions`
        property bool armed: false         // first click done, waiting for the second

        Layout.fillWidth: true
        Layout.preferredHeight: Theme.powerButtonHeight
        radius: Theme.cornerRadius / 2
        color: armed ? Theme.danger : mouse.containsMouse ? Theme.surface : "transparent"

        Behavior on color {
            ColorAnimation {
                duration: Theme.animDuration
                easing.type: Theme.animEasing
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: Theme.spacing / 3

            Glyph {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.modelData.icon
                color: tile.armed ? Theme.bg : Theme.fg
                font.pixelSize: Theme.iconSize + 4
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.armed ? "Confirm?" : tile.modelData.label
                color: tile.armed ? Theme.bg : Theme.fgDim
                font.pixelSize: Theme.smallFontSize
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (!tile.modelData.confirm || tile.armed) {
                    tile.armed = false;
                    tile.modelData.run();
                } else {
                    tile.armed = true;
                    disarm.restart();
                }
            }
        }

        // One-shot (not repeating): only runs for 3 s after a first click.
        Timer {
            id: disarm
            interval: Theme.confirmTimeout
            onTriggered: tile.armed = false
        }

        // Closing the panel cancels a pending confirmation.
        // `Connections` listens to another object's signals; PanelState emits
        // `openChanged` whenever its `open` property changes.
        Connections {
            target: PanelState
            function onOpenChanged() {
                tile.armed = false;
            }
        }
    }

    // GridLayout with one column (vertical) or one row (horizontal).
    GridLayout {
        id: tiles
        anchors {
            fill: parent
            margins: root.vertical ? 0 : Theme.cardPadding / 2
        }
        columns: root.vertical ? 1 : root.order.length
        rowSpacing: Theme.spacing / 3
        columnSpacing: Theme.spacing / 3

        // One tile per action, in `order`. Each tile gets its action object as
        // `modelData` (see PowerTile's `required property var modelData`).
        Repeater {
            model: root.order.map(key => root.actions[key])
            PowerTile {}
        }
    }
}
