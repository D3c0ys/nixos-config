// BarButton — an icon on the bar that opens the panel on a given page, beside
// itself: on hover (after a short pause), or pinned open on click.
// Highlighted (accent colour) while it's the one that opened the panel.
// Depends on: config/Theme.qml, services/PanelState.qml, components/IconButton.qml.
// Used by:    modules/bar/Bar.qml, modules/bar/StatusIcons.qml.
import QtQuick
import qs.config
import qs.services
import qs.components

IconButton {
    id: root

    required property string page        // panel page to open, e.g. "dashboard"
    required property string screenName  // monitor this bar is on
    property string key: page             // identifies this button; unique per bar
    // Open pinned even on hover (for panels that open far from the button,
    // like the power drawer, which you couldn't reach before it closed).
    property bool hoverPins: false

    readonly property bool active: PanelState.isOpenOn(screenName) && PanelState.source === key

    implicitWidth: Theme.barWidth
    implicitHeight: Theme.barButtonSize
    property color idleColor: Theme.fg    // colour when not active (e.g. dimmed when off)
    color: active ? Theme.accent : idleColor

    // Our vertical centre in window coordinates. `mapToItem(null, ...)`
    // converts from this item's own coordinates to the window's, so the
    // panel can line itself up with us wherever we sit in the bar.
    function centreY(): real {
        return mapToItem(null, 0, height / 2).y;
    }

    // Register ourselves, so keybinds/IPC that open our page open beside us.
    Component.onCompleted: PanelState.registerButton(screenName, key, root)

    // `hovered` comes from IconButton (its MouseArea's containsMouse).
    onHoveredChanged: PanelState.iconHovered(page, screenName, centreY(), key, hovered, hoverPins)

    onClicked: PanelState.toggle(page, screenName, centreY(), key)
}
