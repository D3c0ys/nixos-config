# Quickshell desktop shell

A black, monochrome frame around the desktop for niri: a bar on the right, thin
edges elsewhere, and drawers that slide out of the frame with concave corners.

Installed and started by `home/display/quickshell.nix` (systemd user service
`quickshell`). Nix copies this folder into the store and links
`~/.config/quickshell` to that copy, so changes apply on the next rebuild
(which restarts the shell). To iterate without rebuilding: `systemctl --user
stop quickshell; qs -p ~/.nix_config/home/display/quickshell` (hot-reloads
on save), then rebuild.

## Everyday commands

| What | Command |
|---|---|
| Watch logs / QML errors | `qs log -f` |
| Restart (if a reload didn't take, e.g. after adding/removing files) | `systemctl --user restart quickshell` |
| Open/close a panel | `qs ipc call panel toggle <page>` (`dashboard`, `network`, `audio`, `calendar`, `power`, `launcher`, `wallpaper`) |
| What's open | `qs ipc call panel state` |
| Show the OSD | `qs ipc call osd brightness`, `qs ipc call osd trigger volume` |
| Lock the screen | `qs ipc call lock lock` (also **Super+Alt+L**, power menu) |
| Lock state | `qs ipc call lock state` |

Keys (in `../niri/config.kdl`): tap **Super** = dashboard (via keyd, see
`hosts/alephnull/default.nix`), **Mod+D** = app launcher, **Mod+Shift+W** =
wallpaper picker; volume / mic / brightness keys show the OSD.

Don't also run `qs` by hand while the service runs: you'd get two shells.

## Layout

```
shell.qml            entry point: per screen, 4 × Exclusion + 1 × Drawers
config/Theme.qml     EVERY colour, size, font and animation timing
services/            data and logic, no UI (singletons)
modules/             what's on screen
  Exclusion.qml        invisible strips that reserve the frame's space
  Drawers.qml          the one full-screen window that draws everything
  Frame.qml            the black frame (screen minus a rounded hole)
  bar/                 bar content: buttons, workspaces, clock, status icons
  panel/               the drawers you open: right panel + its pages, power
                       (left), launcher and wallpaper picker (bottom)
  popups/              things that appear by themselves: notifications (top), OSD (bottom)
  lock/                the lock screen: session lock, decoy + password box, glass shatter
components/          small reusable pieces: Drawer, buttons, slider, toggle, …
```

Rules the code follows:

- **Widgets never run commands.** They call a service (`Audio.setVolume(…)`,
  `Power.reboot()`), and services do the work.
- **No hard-coded colours or sizes** outside `config/Theme.qml`.
- **Every file starts with a header**: what it is, what it depends on, who uses it.

### How the pieces fit

- **One window per screen** (`Drawers.qml`) holds the frame, bar and every
  drawer, so they can look like one surface with no seams. Its input `mask`
  lets clicks through everywhere except the bar and open drawers.
- **`components/Drawer.qml`** is the slide-out mechanics for all drawers:
  give it an `edge` (`right`, `left`, `top`, `bottom`), a size and content.
  It animates open/close, draws the shape with concave joints
  (`DrawerShape.qml`), clips the content and stops clicks falling through.
- **`services/PanelState.qml`** decides what's open: one panel at a time, on
  one screen, next to the button that opened it. Clicking another button
  closes the open panel first, then opens the new one.

## Add a bar button

1. Pick an icon: add it to `components/Icons.qml` (look the codepoint up in
   Nerd Fonts' `glyphnames.json`; codepoints above `0xffff` work via `g()`).
2. Add a `BarButton` to `modules/bar/Bar.qml` (top or bottom group) or to
   `modules/bar/StatusIcons.qml`:

   ```qml
   BarButton {
       screenName: root.screenName
       page: "mypage"        // the panel page it opens
       key: "mybutton"       // unique per bar; defaults to `page`
       icon: Icons.something
   }
   ```

   That's all: it highlights while its panel is open, and the panel opens
   beside it. For a button that does something else instead (no panel), use
   `components/IconButton.qml` and call a service in `onClicked`.
3. Optional: in `services/PanelState.qml`, add `mypage: "mybutton"` to
   `pageButtons`, so `qs ipc call panel toggle mypage` (e.g. from a niri
   keybind) opens beside your button too.

## Add a panel page (right-hand panel)

1. Create `modules/panel/MyPage.qml`, a `ColumnLayout` of cards, e.g.:

   ```qml
   import QtQuick
   import QtQuick.Layouts
   import qs.config
   import qs.services
   import qs.components

   ColumnLayout {
       spacing: Theme.spacing

       StyledText {
           text: "My page"
           font.bold: true
       }
       Card {
           Layout.fillWidth: true
           implicitHeight: Theme.rowHeight + Theme.cardPadding * 2
           // …your content, bound to a service…
       }
   }
   ```

   The panel sizes itself to the page's height (and scrolls if it's taller
   than the screen). The page only exists while the panel is open.
2. In `modules/panel/Panel.qml`: add `"mypage"` to the list in `open:`, a
   `case "mypage": return myPage;` to the Loader's `switch`, and a
   `Component { id: myPage; MyPage {} }` at the bottom.
3. Give it a button (above).

For a drawer from another edge, copy `modules/panel/PowerDrawer.qml` (left) or
`LauncherDrawer.qml` (bottom), place it in `modules/Drawers.qml`, and add it to
the `mask`.

## Gotchas

- **No curly brace in a header comment above the imports.** Quickshell's
  import scanner stops at the first line containing one, and the imports below
  are missed (`module "qs.xxx" is not installed`).
- **Singletons are created on first use.** Anything that must run from login
  (the notification daemon, the app list) is touched in `shell.qml`.
- **Names starting with `on` + a capital** (`onSurface`) are signal handlers
  in QML; don't use them as property names.
- **A file in a folder hides a singleton of the same name** from that folder
  (hence `popups/OsdPopup.qml`, not `Osd.qml`, next to `services/Osd.qml`).
- **Hot reload can miss changes** after files are added, moved or removed:
  restart the service.

## Lock screen

`services/Lock.qml` (logic) and `modules/lock/` (looks). Locking takes a
screenshot of each monitor first, so the locked screen looks like the
desktop; nothing reacts to the mouse. A key press blurs it and shows the
password box. A wrong password shakes it red; the third breaks it like glass
and starts a lockout (30 s, doubling each time). Attempts, lockout and the
screenshots live in `$XDG_RUNTIME_DIR/qs-lock/` (RAM, yours only), so a
shell restart while locked re-locks with the lockout still running.

If it's ever broken while locked: Ctrl+Alt+F3, log in, then
`WAYLAND_DISPLAY=wayland-1 swaylock`, and unlock with your password there.

## Wallpapers

Put images in `home/display/wallpapers/`, `git add` them, rebuild.
`home/display/wallpaper.nix` lists them in `~/.local/share/wallpapers.json`;
the picker reads that list. awww remembers the last wallpaper per screen.
