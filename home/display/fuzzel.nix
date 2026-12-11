{ ... }:
let
  p = import ./palette.nix;
in
{
  programs.fuzzel = {
    enable = true;
    settings = {
      main.font = "${p.font}:size=11";
      border = {
        width = 1;
        radius = p.radius;
      };
      # RRGGBBAA — the last 2 hex digits are the opacity.
      colors = {
        background      = "${p.surface}${p.alphaHex}";
        text            = "${p.onSurface}ff";
        prompt          = "${p.primary}ff";
        input           = "${p.onSurface}ff";
        placeholder     = "${p.onSurfaceVariant}ff";
        match           = "${p.primary}ff";
        selection       = "${p.surfaceContainer}ff";
        selection-text  = "${p.onSurface}ff";
        selection-match = "${p.primary}ff";
        border          = "${p.outlineVariant}ff";
      };
    };
  };
}
