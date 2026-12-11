// PanelState — which panel is open, on which monitor, next to which bar
// button, whether it's pinned, and the hover-to-open logic.
// Depends on: config/Theme.qml (hover delays), services/Niri.qml (focused
//             monitor, for IPC calls).
// Used by:    modules/Drawers.qml (mask, focus, Escape), modules/panel/Panel.qml
//             and the other drawers (open, page, position, hover), modules/bar/
//             BarButton.qml, Clock.qml and Bar.qml (toggle, hover, active state).
//
// It's a singleton so the bar, the panels and anything else share one source
// of truth: a button calls PanelState.toggle(...), and every binding that
// reads PanelState re-evaluates on its own; nobody has to notify anyone.
//
// Only one panel is ever open. Pages: "dashboard", "network", "bluetooth",
// "audio", "battery", "calendar" (right panel), "power" (left drawer),
// "launcher" and "wallpaper" (bottom drawers).
//
// Hover vs click:
//   - Hovering a bar icon opens its panel after a short pause (hoverOpenDelay),
//     so sweeping the mouse along the bar doesn't fire every panel on the way.
//     A hover-opened panel is NOT pinned: once the mouse has left the icon,
//     the bar and the panel for hoverCloseDelay, it closes.
//   - Clicking an icon pins its panel (click it again to close). Keybinds and
//     IPC open pinned too. Typing in a panel pins it (see pin()).
//   - Hovering past other icons never replaces a pinned panel.
//
// Switching panels:
//   - Between two right-hand pages (rightPages): the panel stays open and
//     morphs into the new one: glides to the new icon, resizes, fades the new
//     page in (see Panel.qml).
//   - To or from a drawer elsewhere (power on the left, launcher / wallpaper at
//     the bottom): the open one closes, then the new one opens.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property bool open: false
    property string page: "dashboard"
    property string screenName: ""   // monitor the panel is open on, e.g. "eDP-1"
    property string source: ""       // which button opened it, e.g. "wifi"
    property real anchorY: -1        // that button's vertical centre on screen; -1 = centre the panel
    property bool pinned: false      // stays open until closed explicitly

    // A panel waiting to open once the current one has finished closing.
    property var pending: null

    // The bar buttons themselves, so opening a page from IPC / a keybind (e.g.
    // tapping Super) behaves exactly like clicking that button: same position,
    // same highlighted icon. Keys: "<screen>/<button key>" → the button item.
    // Items, not positions: a position stored at startup can be stale (the
    // bar isn't laid out yet), so it's measured only when needed.
    // A plain JS object: written by buttons, read on demand, no bindings.
    property var buttons: ({})

    // Pages shown in the right-hand panel. Switching between two of these
    // doesn't close the panel: it morphs (glides, resizes, cross-fades).
    readonly property var rightPages: ["dashboard", "network", "bluetooth", "audio", "battery", "calendar"]

    // Which bar button belongs to which page.
    readonly property var pageButtons: ({
        dashboard: "dashboard",
        network: "wifi",
        audio: "volume",
        bluetooth: "bluetooth",
        battery: "battery",
        calendar: "calendar",
        power: "power"
    })

    function registerButton(screen: string, key: string, item: var): void {
        buttons[screen + "/" + key] = item;
    }

    // Vertical centre of a registered button in window coordinates, or -1
    // (= centre the panel) if there's none. `mapToItem(null, ...)` converts
    // from the button's own coordinates to the window's.
    function buttonCentre(screen: string, key: string): real {
        const item = buttons[screen + "/" + key];
        return item ? item.mapToItem(null, 0, item.height / 2).y : -1;
    }

    // Singletons are created lazily, on first use. Binding to Niri here (and
    // PanelState is used by every Drawers at startup) starts niri's event stream
    // right away, so the focused monitor is already known by the first IPC call.
    readonly property string focusedOutput: Niri.focusedOutput

    // True if a panel should be shown on monitor `name`.
    function isOpenOn(name: string): bool {
        return open && screenName === name;
    }

    // ── Click / keybind / IPC ──
    // The open panel's own button, hover-opened → pin it (keep it open).
    // The open panel's own button, already pinned → close it.
    // Another right-hand page while one is open → morph into it (switchTo()).
    // Any other change while open → close the open one first, then open the
    // new one when its close animation is done (drawerClosed()).
    // Nothing open → open right away.
    function toggle(newPage: string, name: string, y: real, from: string): void {
        openDelay.stop();
        hoverRequest = null;
        const request = { page: newPage, screenName: name, anchorY: y, source: from, pinned: true };
        if (open && screenName === name && source === from) {
            if (pinned)
                close();
            else
                pin();
        } else {
            replaceWith(request);
        }
    }

    // Open `request`, whatever is open now.
    function replaceWith(request: var): void {
        if (canMorph(request)) {
            switchTo(request);
        } else if (open) {
            pending = request;
            open = false;
        } else {
            pending = null;
            show(request);
        }
    }

    // Both the open page and the new one live in the right-hand panel, on the
    // same screen: the panel can stay open and just change.
    function canMorph(request: var): bool {
        return open && screenName === request.screenName
            && rightPages.includes(page) && rightPages.includes(request.page);
    }

    // Change the open panel in place. Panel.qml animates the rest: its `y`
    // follows anchorY, its height follows the new page, the page fades in.
    function switchTo(request: var): void {
        pending = null;
        page = request.page;
        anchorY = request.anchorY;
        source = request.source;
        pinned = request.pinned;
        checkHover();
    }

    function show(request: var): void {
        // Position and page are set BEFORE `open`, while the drawer is still
        // hidden, so it appears in place instead of sliding across the screen.
        page = request.page;
        screenName = request.screenName;
        anchorY = request.anchorY;
        source = request.source;
        pinned = request.pinned;
        open = true;
        checkHover();
    }

    // Keep the open panel open until it's closed explicitly.
    function pin(): void {
        pinned = true;
        closeDelay.stop();
    }

    // Escape, click outside, or the pinned panel's button again: close, and
    // forget any panel that was waiting to open.
    function close(): void {
        pending = null;
        hoverRequest = null;
        openDelay.stop();
        closeDelay.stop();
        pinned = false;
        open = false;
    }

    // Called by a drawer when it has completely finished closing.
    function drawerClosed(): void {
        if (pending !== null && !open) {
            const next = pending;
            pending = null;
            show(next);
        }
    }

    // ── Hover ──
    // Things the mouse is over that keep a hover-opened panel open: the bar,
    // the bar icons and the panels. id → true. (A plain object; read on demand.)
    property var hovered: ({})
    property var hoverRequest: null   // the panel to open when openDelay fires

    function setHovered(id: string, on: bool): void {
        if (on)
            hovered[id] = true;
        else
            delete hovered[id];
        checkHover();
    }

    // Start the close countdown when a hover-opened panel has lost the mouse;
    // cancel it when the mouse comes back.
    function checkHover(): void {
        if (open && !pinned && Object.keys(hovered).length === 0)
            closeDelay.restart();
        else
            closeDelay.stop();
    }

    // A bar icon gained/lost the mouse. `pins`: open pinned anyway (the power
    // button: its drawer is on the far side of the screen, out of reach
    // before the close countdown would end).
    function iconHovered(newPage: string, name: string, y: real, from: string, on: bool, pins: bool): void {
        setHovered("icon:" + name + "/" + from, on);
        if (on) {
            hoverRequest = { page: newPage, screenName: name, anchorY: y, source: from, pinned: pins };
            openDelay.restart();
        } else if (hoverRequest && hoverRequest.source === from) {
            hoverRequest = null;
            openDelay.stop();
        }
    }

    function hoverOpen(request: var): void {
        if (open && screenName === request.screenName && source === request.source)
            return;                       // already showing it
        if (open && pinned)
            return;                       // don't replace a pinned panel
        replaceWith(request);             // morph, or close-then-open, or open
    }

    // One-shot timers that only run around hover changes; nothing repeats.
    Timer {
        id: openDelay
        interval: Theme.hoverOpenDelay
        onTriggered: {
            const request = root.hoverRequest;
            root.hoverRequest = null;
            if (request)
                root.hoverOpen(request);
        }
    }
    Timer {
        id: closeDelay
        interval: Theme.hoverCloseDelay
        onTriggered: {
            if (root.open && !root.pinned && Object.keys(root.hovered).length === 0)
                root.close();
        }
    }

    // Lets you drive the panels from a terminal or a niri keybind:
    //   qs ipc call panel toggle dashboard   (or network, audio, calendar, power, …)
    //   qs ipc call panel close
    // It acts like clicking that page's bar button on the focused monitor
    // (opens pinned beside it, highlights it; again = close). IPC functions
    // need explicit types.
    IpcHandler {
        target: "panel"

        function toggle(page: string): void {
            const screen = root.focusedOutput;
            const key = root.pageButtons[page] ?? page;
            root.toggle(page, screen, root.buttonCentre(screen, key), key);
        }
        function close(): void {
            root.close();
        }
        // For debugging: `qs ipc call panel state` prints what's open.
        function state(): string {
            return JSON.stringify({ open: root.open, page: root.page, screen: root.screenName, anchorY: root.anchorY,
                                    source: root.source, pinned: root.pinned, pending: root.pending,
                                    hovered: Object.keys(root.hovered) });
        }
    }
}
