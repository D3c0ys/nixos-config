{ ... }:
let
  p = import ./palette.nix;
in
{
  # Notifications. Started on demand over D-Bus when the first one arrives.
  services.mako = {
    enable = true;
    settings = {
      font = "${p.font} 11";
      anchor = "top-right";
      margin = "10";
      padding = "12";
      width = 360;
      border-size = 1;
      border-radius = p.radius;
      default-timeout = 5000;

      background-color = "#${p.surface}${p.alphaHex}";
      text-color = "#${p.onSurface}";
      border-color = "#${p.outlineVariant}";
      progress-color = "over #${p.surfaceContainer}";

      "urgency=low" = {
        text-color = "#${p.onSurfaceVariant}";
      };
      "urgency=critical" = {
        border-color = "#${p.error}";
        default-timeout = 0;   # stays until dismissed
      };
    };
  };
}
