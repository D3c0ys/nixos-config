# Monochrome dark palette: greys only, things are told apart by brightness.
# Same role names as Noctalia's palettes (the layout is still Noctalia-style).
# Shared by waybar, mako, swayosd and fuzzel so the whole desktop stays in sync.
# Import with: palette = import ./palette.nix;
rec {
  # Hex without '#', so it can be used as "#${surface}" or with an alpha suffix.
  primary          = "ffffff";  # white — active workspace, highlights
  onPrimary        = "111111";
  secondary        = "c8c8c8";  # light grey
  tertiary         = "a8a8a8";  # mid grey — progress bars, hover
  error            = "ffffff";  # white — critical / low battery (brightest thing on screen)
  surface          = "111111";  # near-black — main background
  surfaceContainer = "262626";  # slightly lighter — cards, selection
  onSurface        = "e0e0e0";  # main text
  onSurfaceVariant = "8a8a8a";  # dimmed text
  outlineVariant   = "3a3a3a";  # borders

  # Background opacity used everywhere (0.0–1.0). Lower = more see-through.
  opacity = 0.80;

  # Same as `opacity`, as a 2-digit hex suffix for RRGGBBAA formats (mako, fuzzel).
  alphaHex = "cc";

  # "r, g, b" for CSS rgba(), e.g. rgba(${rgb surface}, 0.8)
  rgb = hex:
    let
      digits = { "0"=0; "1"=1; "2"=2; "3"=3; "4"=4; "5"=5; "6"=6; "7"=7; "8"=8; "9"=9;
                 "a"=10; "b"=11; "c"=12; "d"=13; "e"=14; "f"=15; };
      byte = i: digits.${builtins.substring i 1 hex} * 16 + digits.${builtins.substring (i + 1) 1 hex};
    in "${toString (byte 0)}, ${toString (byte 2)}, ${toString (byte 4)}";

  font = "JetBrainsMono Nerd Font";
  radius = 12;  # Noctalia's default bar/panel corner radius
}
