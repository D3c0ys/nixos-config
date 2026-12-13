{ config, pkgs, ... }:
# The Quickshell desktop shell (bar, panels, notifications, OSD, launcher,
# wallpaper picker). The QML lives in ./quickshell/; see its README.md.
#
# System-level pieces it relies on are in hosts/alephnull/default.nix:
#   services.upower (battery), hardware.bluetooth (BlueZ),
#   networking.networkmanager (Wi-Fi), services.keyd (tap Super → dashboard).
{
  programs.quickshell = {
    enable = true; # installs pkgs.quickshell (`qs`)

    # Started as a systemd user service with the graphical session, instead of
    # niri's `spawn-at-startup "qs"` (the spec's suggestion): systemd restarts
    # it if it ever crashes, and `systemctl --user restart quickshell` /
    # `journalctl --user -u quickshell` work. Live reload on save is unaffected.
    systemd.enable = true;
  };

  # Live link to the QML in this repo (like niri's config.kdl): edit a .qml
  # file and the shell reloads instantly, no rebuild needed.
  xdg.configFile."quickshell".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.nix_config/home/display/quickshell";

  # Programs the shell calls or draws with.
  home.packages = with pkgs; [
    nerd-fonts.jetbrains-mono # Theme.font / Theme.iconFont (text and every icon)
    brightnessctl # services/Brightness.qml, niri brightness keys
    wireplumber # `wpctl`: niri volume / mic keys
    grim # services/Lock.qml: the decoy screenshot the lock screen shows
    # Not used by the shell any more; kept as an emergency unlocker. If the
    # Quickshell lock screen ever breaks while locked, switch to a TTY
    # (Ctrl+Alt+F3), log in, and run: WAYLAND_DISPLAY=wayland-1 swaylock
    # niri hands the lock to it; type your password there to unlock.
    swaylock
    awww # wallpaper daemon driven by services/Wallpaper.qml
  ];
}
