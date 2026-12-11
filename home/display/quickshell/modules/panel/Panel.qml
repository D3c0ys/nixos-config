// Panel — the drawer that slides out of the bar (right edge). Shows one page,
// picked by PanelState.page: "dashboard", "network", "bluetooth", "audio",
// "battery" or "calendar". ("power", "launcher" and "wallpaper" have their own
// drawers on the left / bottom, so this one stays closed for those.)
// Depends on: config/Theme.qml, services/PanelState.qml, components/Drawer.qml,
//             modules/panel/[Dashboard, NetworkPage, BluetoothPage, AudioPage, BatteryPage, CalendarPage].qml.
// Used by:    modules/Drawers.qml (right edge against the bar, part of the input mask).
//
// Slide mechanics (width animation, shape, clipping) live in Drawer.qml.
//
// Vertical position: centred on the bar button that opened it
// (PanelState.anchorY), then clamped into [minY, maxY] so it never leaves the
// frame. When opening from closed it just appears in place.
//
// Switching pages while open (PanelState.switchTo) morphs the panel instead of
// closing it. Three things happen at once, all over animDuration:
//   - `Behavior on y` glides it to the new button;
//   - Drawer's `Behavior on height` resizes it to the new page;
//   - the new page fades in (`fadeIn`).
// `y` is computed from the FINAL height (`targetHeight`), not the animated
// one: otherwise the glide's target would move every frame as the height
// animates, and the two motions would fight instead of landing together.
import QtQuick
import qs.config
import qs.services
import qs.components

Drawer {
    id: root

    required property string screenName   // monitor this panel belongs to
    // Allowed vertical range for this item (joints included), set by Drawers.
    property real minY: 0
    property real maxY: 0

    // The page we show. Follows PanelState.page, but only for right-hand pages:
    // when the panel closes because, say, the power drawer is opening, the
    // content stays as it was instead of flashing another page while sliding shut.
    property string shownPage: "dashboard"
    Connections {
        target: PanelState
        function onPageChanged() {
            if (PanelState.rightPages.includes(PanelState.page))
                root.shownPage = PanelState.page;
        }
    }

    edge: "right"
    openWidth: Theme.panelWidth
    open: PanelState.isOpenOn(screenName) && PanelState.rightPages.includes(PanelState.page)
    // Fully closed → let a panel that was waiting for us open now.
    onClosed: PanelState.drawerClosed()

    // The mouse over this panel keeps it open when it was opened by hover.
    HoverHandler {
        onHoveredChanged: PanelState.setHovered("panel:" + root.screenName, hovered)
    }
    bodyHeight: Math.min(content.implicitHeight, maxY - minY - Theme.cornerRadius * 2)

    // The height we're animating towards (the real `height` lags behind it).
    readonly property real targetHeight: bodyHeight + Theme.cornerRadius * 2

    // Centre on the button (or on the allowed range if opened without one),
    // then clamp so the whole panel stays between minY and maxY.
    y: {
        const want = PanelState.anchorY < 0
            ? (minY + maxY - targetHeight) / 2
            : PanelState.anchorY - targetHeight / 2;
        return Math.max(minY, Math.min(want, maxY - targetHeight));
    }

    // Only animate moves while visible. PanelState sets the new position before
    // `open`, so when opening from closed the jump happens while still hidden.
    Behavior on y {
        enabled: root.visible
        NumberAnimation {
            duration: Theme.animDuration
            easing.type: Theme.animEasing
        }
    }

    // Scrolls when the page is taller than the screen allows; otherwise it
    // fits exactly and can't be dragged (`interactive` is false).
    Flickable {
        id: content
        anchors.fill: parent
        implicitHeight: page.implicitHeight + Theme.panelPadding * 2
        contentWidth: width
        contentHeight: implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        // A Loader creates the page and destroys it again when `active` turns
        // false: once the panel has fully closed, the page (and its bindings to
        // services) is freed, so a closed panel does no work at all.
        Loader {
            id: page
            x: Theme.panelPadding
            y: Theme.panelPadding
            width: parent.width - Theme.panelPadding * 2
            active: root.open || root.visible
            sourceComponent: {
                switch (root.shownPage) {
                case "network":
                    return networkPage;
                case "bluetooth":
                    return bluetoothPage;
                case "audio":
                    return audioPage;
                case "battery":
                    return batteryPage;
                case "calendar":
                    return calendarPage;
                default:
                    return dashboardPage;
                }
            }

            // A new page while we're on screen = a switch: fade it in while
            // the panel glides and resizes. (On a normal open we're still
            // hidden when it loads, so it just slides out with the panel.)
            onLoaded: {
                if (root.visible)
                    fadeIn.restart();
                else
                    opacity = 1;
            }
        }
    }

    NumberAnimation {
        id: fadeIn
        target: page
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.animDuration
        easing.type: Theme.animEasing
    }

    // Component = a recipe for an object, not an object yet; the Loader above
    // decides when to actually create one.
    Component {
        id: dashboardPage
        Dashboard {}
    }
    Component {
        id: networkPage
        NetworkPage {}
    }
    Component {
        id: audioPage
        AudioPage {}
    }
    Component {
        id: calendarPage
        CalendarPage {}
    }
    Component {
        id: bluetoothPage
        BluetoothPage {}
    }
    Component {
        id: batteryPage
        BatteryPage {}
    }
}
