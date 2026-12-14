# "Modes": feature sets that can be switched on and off as a group.
#
# Each mode is a module with a `modes.<name>.enable` option. They are all
# off in the base system; hosts/alephnull/default.nix turns them on inside
# specialisations, so each mode becomes its own boot entry / switchable system:
#
#   sudo nixos-rebuild switch --flake .#alephnull --specialisation sdr
#   sudo nixos-rebuild switch --flake .#alephnull        # back to base
#
# Each mode also sets `modes.theme`, the Quickshell palette, so the desktop
# shows which mode is active (home/display/quickshell.nix writes it into
# Theme.qml). Two modes enabled together both set it: pick one with
# lib.mkForce in that specialisation.
{ lib, ... }:

let
  colour = default: lib.mkOption { type = lib.types.str; inherit default; };
in
{
  imports = [
    ./sdr.nix
    ./pentest.nix
    ./dev.nix
  ];

  # Defaults = the normal monochrome look (same values as Theme.qml).
  options.modes.theme = {
    bg      = colour "#000000";  # frame / bar / panels
    surface = colour "#161616";  # cards inside panels
    accent  = colour "#ffffff";  # active / highlighted / selected
  };
}
