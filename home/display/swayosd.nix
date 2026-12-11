{ pkgs, ... }:
let
  p = import ./palette.nix;
in
{
  # Volume / brightness pop-up. niri's media keys call `swayosd-client`.
  services.swayosd = {
    enable = true;
    topMargin = 0.85;   # near the bottom of the screen
    stylePath = pkgs.writeText "swayosd.css" ''
      window#osd {
        border-radius: 999px;
        border: 1px solid #${p.outlineVariant};
        background: rgba(${p.rgb p.surface}, ${toString p.opacity});
      }
      window#osd #container { margin: 16px; }

      window#osd image,
      window#osd label { color: #${p.onSurface}; }

      window#osd progressbar:disabled,
      window#osd image:disabled { opacity: 0.5; }

      window#osd progressbar,
      window#osd segmentedprogress {
        min-height: 6px;
        border-radius: 999px;
        background: transparent;
        border: none;
      }
      window#osd trough,
      window#osd segment {
        min-height: inherit;
        border-radius: inherit;
        border: none;
        background: #${p.outlineVariant};
      }
      window#osd progress,
      window#osd segment.active {
        min-height: inherit;
        border-radius: inherit;
        border: none;
        background: #${p.tertiary};
      }
      window#osd segment { margin-left: 8px; }
      window#osd segment:first-child { margin-left: 0; }
    '';
  };
}
