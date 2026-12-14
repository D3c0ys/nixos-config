# "Modes": feature sets that can be switched on and off as a group.
#
# Each mode is a module with a `modes.<name>.enable` option. They are all
# off in the base system; hosts/alephnull/default.nix turns them on inside
# specialisations, so each mode becomes its own boot entry / switchable system:
#
#   sudo nixos-rebuild switch --flake .#alephnull --specialisation sdr
#   sudo nixos-rebuild switch --flake .#alephnull        # back to base
{
  imports = [
    ./sdr.nix
    ./pentest.nix
    ./dev.nix
  ];
}
