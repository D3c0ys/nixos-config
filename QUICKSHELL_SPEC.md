# Quickshell Desktop Shell — Build Spec

You are building a custom desktop shell with **Quickshell** (QML). Read this whole file before writing code, then build it in the milestone order at the bottom. After each milestone, stop and tell me what to test.

---

## 1. Environment (do not change these)

| Item | Value |
|---|---|
| OS | NixOS, flake-based, Home Manager |
| Compositor | **niri** (from nixpkgs), Wayland only |
| Machine | ThinkPad X1 Carbon Gen 9, single internal display `eDP-1`, 1920x1200 at scale 1.25 |
| GPU | Intel Iris Xe (integrated), so **battery matters** |
| Quickshell | the version in nixpkgs (`pkgs.quickshell`) |
| Config location | `~/nixos/quickshell/`, symlinked to `~/.config/quickshell` |
| Run / reload | `qs` (reloads on save, prints QML errors to the terminal) |

**Quickshell's API changes between versions.** Before using any Quickshell type or property, check it against the docs for the installed version (`qs --version`, https://quickshell.org/docs/). Do not guess property names. If something in this spec doesn't exist in the installed version, tell me and propose the closest alternative.

---

## 2. What I want (visual goal)

A vertical **bar attached to the RIGHT edge** of the screen. It is not a floating widget: it touches the top, right, and bottom edges with no margin.

Clicking a button on the bar makes a **panel slide out of the bar** to the left. The bar and panel must look like **one continuous surface**:

- same background color, no border or gap between them
- **concave (inverted) rounded corners** where the panel's top and bottom edges meet the bar
- the panel animates its width from 0 to full, as if it grows out of the bar
- the bar's screen-facing corners (top-left and bottom-left of the bar strip) also get concave corners, so the bar looks like a rounded screen frame

```
┌──────────────────────────────────────┬──┐
│                                ╭─────┤  │ ← concave corner
│      normal windows            │PANEL│B │
│      (clicks pass through)     │     │A │ ← bar (right edge)
│                                ╰─────┤R │ ← concave corner
│                                      │  │
└──────────────────────────────────────┴──┘
```

---

## 3. Architecture (important: follow this)

### 3.1 Two windows per screen

1. **`Exclusion.qml`**: a `PanelWindow` anchored top/bottom/right, width = bar width, `exclusiveZone` = bar width, transparent, empty input mask. Its **only** job is to reserve screen space so niri tiles windows next to the bar, not under it.
2. **`Drawers.qml`**: a single `PanelWindow` anchored on all four sides (full screen), transparent, `exclusionMode: Ignore`. It contains the **bar, the panel, and all concave corners**. A `mask: Region` limits input to the bar + the open panel, so clicks elsewhere reach normal windows.

Why: two separate layer-shell windows (bar window + panel window) always show a seam and can't animate across each other. Everything visible lives in `Drawers.qml`.

### 3.2 Closing the panel

The panel closes when:
- the same bar button is clicked again
- `Escape` is pressed while it's open (the window needs `OnDemand` keyboard focus only while open, `None` while closed)
- the user clicks anywhere outside the panel: while open, add a full-screen transparent `MouseArea` behind the panel and include it in the mask; remove it from the mask when closed

### 3.3 Separation of concerns

- `services/` = data and logic, **no UI**. Singletons (`pragma Singleton`).
- `modules/` = what's shown. Widgets **never** run shell commands directly; they call a service.
- `components/` = small reusable visual pieces.
- `config/Theme.qml` = **every** color, size, radius, font, and animation duration. No hard-coded colors or sizes anywhere else.

### 3.4 Per-monitor

`shell.qml` uses `Variants { model: Quickshell.screens }` to create one `Exclusion` + one `Drawers` per screen.

---

## 4. File structure

```
quickshell/
├── shell.qml
├── config/
│   └── Theme.qml              # singleton
├── services/
│   ├── PanelState.qml         # singleton: open (bool), page (string), toggle(page)
│   ├── Notifs.qml             # NotificationServer, tracked list, dismiss/clear
│   ├── Media.qml              # Mpris: active player, play/pause/next/prev
│   ├── Audio.qml              # Pipewire: default sink volume/mute
│   ├── Battery.qml            # UPower: percent, charging, time remaining
│   ├── Network.qml            # Wi-Fi state/SSID via nmcli (Process)
│   ├── Bluetooth.qml          # Quickshell.Bluetooth: powered, connected devices
│   ├── Brightness.qml         # brightnessctl via Process
│   └── Power.qml              # suspend / reboot / poweroff / lock / logout
├── modules/
│   ├── Exclusion.qml
│   ├── Drawers.qml
│   ├── bar/
│   │   ├── Bar.qml
│   │   ├── BarButton.qml
│   │   ├── Workspaces.qml     # niri workspaces (see §6)
│   │   ├── Clock.qml          # vertical: HH / MM
│   │   └── StatusIcons.qml    # wifi, bluetooth, volume, battery
│   ├── panel/
│   │   ├── Panel.qml          # container; shows a page based on PanelState.page
│   │   ├── Dashboard.qml      # the main page (layout in §5)
│   │   ├── Calendar.qml
│   │   ├── DeviceStatus.qml
│   │   ├── MediaPlayer.qml
│   │   ├── Notifications.qml
│   │   └── PowerMenu.qml
│   └── popups/
│       └── NotificationToasts.qml   # milestone 6
└── components/
    ├── RoundCorner.qml        # concave corner, rotatable
    ├── IconButton.qml
    ├── Toggle.qml
    ├── Slider.qml
    └── StyledText.qml
```

---

## 5. Features

### Bar (top to bottom)
1. Launcher/dashboard button: opens the panel on the `dashboard` page
2. niri workspace indicators (dots; the active one highlighted; click to switch)
3. *(spacer)*
4. Clock, stacked vertically (`14` / `20`)
5. Status icons: wifi, bluetooth, volume, battery (click → panel opens on the related page later; for now all open `dashboard`)
6. Power icon: opens the panel with the power menu visible

### Panel: `Dashboard` page (top to bottom)
1. **Header**: large time `HH:MM:SS` + full date (`Saturday, 21 November 2026`)
2. **Calendar**: month grid, prev/next month buttons, a "Today" button, today highlighted, Sunday-first, other-month days dimmed
3. **Device status**: battery % + charging state + time left; volume slider + mute; brightness slider; wifi toggle + SSID; bluetooth toggle + connected device name
4. **Media player**: only visible when an MPRIS player exists. Title, artist, album art if available, play/pause/prev/next, progress bar
5. **Notifications**: newest first, app name + summary + body (max 3 lines), per-item dismiss, "Clear all", Do Not Disturb toggle, empty state "No notifications"
6. **Power row** (bottom): Lock, Suspend, Logout, Reboot, Power off. **Reboot / Power off / Logout require a confirm click** (the first click turns the button red with "Confirm?"; a second click within 3 s executes; otherwise it resets)

Panel size: width 420 px, height = content height capped at screen height minus margins; scrolls if taller.

### Power commands (in `services/Power.qml`)
- suspend: `systemctl suspend`
- reboot: `systemctl reboot`
- poweroff: `systemctl poweroff`
- lock: `swaylock`
- logout: `niri msg action quit --skip-confirmation`

Use `Quickshell.execDetached([...])` or `Process` from `Quickshell.Io`, whichever the installed version supports.

---

## 6. niri integration

- Workspaces: use `niri msg --json event-stream` in a long-running `Process` (from `Quickshell.Io`) and parse each JSON line to keep the workspace list up to date. **Do not poll.**
- Switching: `niri msg action focus-workspace <idx>`.
- Set `WlrLayershell.namespace` to `"qs-drawers"` on `Drawers` and `"qs-exclusion"` on `Exclusion`, so I can target them with niri `layer-rule`s.

---

## 7. Visual style (`Theme.qml`)

```
bg            #1a1b26   (bar + panel + corners, all the same)
surface       #24283b   (cards inside the panel)
fg            #c0caf5
fgDim         #565f89
accent        #7aa2f7
warn          #e0af68
danger        #f7768e
barWidth      44
panelWidth    420
cornerRadius  16        (concave corners + card radius)
spacing       12
font          "JetBrainsMono Nerd Font"
iconFont      "JetBrainsMono Nerd Font"  (Nerd Font glyphs for icons)
animDuration  220 ms, Easing.OutCubic
```

---

## 8. Hard constraints

- **Battery first.** No continuously running animations, no audio visualizer, no timers faster than 1 s. The clock updates once per second, using Quickshell's `SystemClock` if available, otherwise a 1 s `Timer`. Prefer event streams/signals over polling. Where polling is unavoidable (wifi, brightness), poll at ≥ 5 s, and only while the panel is open.
- The panel's inner content has a **fixed width** (`panelWidth`) anchored right, so it doesn't reflow while the container animates its width. The container uses `clip: true`.
- Only one notification daemon can run. Assume swaync/mako are **disabled**; the `NotificationServer` in `Notifs.qml` is the daemon.
- No hard-coded paths to `/home/...`; no external scripts unless necessary (if needed, put them in `quickshell/scripts/` and call them by relative path via `Quickshell.shellDir`).
- Every file gets a short header comment: what it is, what it depends on, what depends on it.
- Explain non-obvious QML (bindings, `Behavior`, masks, singletons) in comments. I want to learn from this code and extend it myself.

---

## 9. Nix integration (milestone 7)

- Add `pkgs.quickshell` and the fonts to Home Manager.
- Link the config live: `xdg.configFile."quickshell".source = config.lib.file.mkOutOfStoreSymlink "/home/lain/nixos/quickshell";`
- niri: `spawn-at-startup "qs"` in `config.kdl`.
- Dependencies used by services: `brightnessctl`, `networkmanager` (nmcli), `swaylock`, `wireplumber`.

---

## 10. Milestones (build in this order, stop after each)

1. **Skeleton**: `shell.qml`, `Theme`, `PanelState`, `Exclusion`, `Drawers` with an empty `Bar` + empty `Panel`. Test: windows tile beside the bar; clicks pass through everywhere except the bar.
2. **Slide-out + corners**: the panel opens and closes from a bar button with the width animation; `RoundCorner` at the panel joints and the bar's screen corners; the three ways of closing from §3.2. Test: looks like one surface, no seams, no flicker.
3. **Bar content**: workspaces (niri event stream), vertical clock, status icons (static icons first).
4. **Services**: Battery, Audio, Brightness, Network, Bluetooth, Power, then `DeviceStatus` + `PowerMenu` with confirm.
5. **Dashboard**: header, Calendar, MediaPlayer, Notifications (with `Notifs` service, DND, clear all).
6. **Notification toasts**: when the panel is closed, new notifications slide out of the bar (same concave-corner style) near the top, auto-hide after 5 s, hover pauses the timer; DND suppresses them.
7. **Nix integration** (§9) and a short `README.md`: structure overview, how to add a new bar button, how to add a new panel page.

## 11. Definition of done
- `qs` starts with **no QML warnings** in the terminal.
- Opening and closing the panel 20 times in a row shows no visual glitches.
- With the panel closed and nothing changing, the shell causes no redraws (check that no timer/animation is running).
- Every feature in §5 works.
