{ pkgs, ... }:
# niri's config, declaratively: ./niri/config.kdl is copied into the Nix store
# at build time and ~/.config/niri/config.kdl points at that copy.
#
# Edits take effect on the next rebuild (niri reloads its config by itself
# when the file changes). The build also runs `niri validate` on it, so a typo
# fails the rebuild instead of breaking your session.
#
# (The compositor itself is enabled system-wide: programs.niri in
# hosts/alephnull/default.nix.)
let
  configFile = ./niri/config.kdl;
in
{
  xdg.configFile."niri/config.kdl".source =
    pkgs.runCommand "niri-config.kdl" { nativeBuildInputs = [ pkgs.niri ]; } ''
      niri validate --config ${configFile}
      cp ${configFile} $out
    '';
}
