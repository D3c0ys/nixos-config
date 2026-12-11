{ pkgs, ... }:
let
  p = import ./palette.nix;

  # Nerd Font glyph from its codepoint, e.g. icon "f313" (Nix has no \u escapes, JSON does).
  icon = cp: builtins.fromJSON "\"\\u${cp}\"";

  # Power menu shown with fuzzel, like Noctalia's session button.
  powerMenu = pkgs.writeShellScript "power-menu" ''
    choice=$(printf 'Lock\nSuspend\nLog out\nReboot\nShut down\n' \
      | ${pkgs.fuzzel}/bin/fuzzel --dmenu --prompt 'Power: ' --lines 5 --width 20)
    case "$choice" in
      Lock)        swaylock ;;
      Suspend)     systemctl suspend ;;
      "Log out")   niri msg action quit --skip-confirmation ;;
      Reboot)      systemctl reboot ;;
      "Shut down") systemctl poweroff ;;
    esac
  '';
in
{
  programs.waybar = {
    enable = true;
    systemd.enable = true;   # started with the graphical session; restarted on rebuild

    settings.main = {
      layer = "top";
      position = "top";
      height = 34;
      # Floating bar like Noctalia: gap from the screen edge and inset from the sides.
      margin-top = 10;
      margin-left = 180;
      margin-right = 180;
      spacing = 6;

      modules-left   = [ "custom/launcher" "niri/workspaces" ];
      modules-center = [ "clock" ];
      modules-right  = [ "tray" "network" "wireplumber" "backlight" "battery" "custom/power" ];

      "custom/launcher" = {
        format = icon "f313";   # NixOS snowflake
        tooltip = false;
        on-click = "fuzzel";
      };

      # Dots instead of numbers; the active one stretches into a pill (styled in CSS).
      "niri/workspaces" = {
        format = "{icon}";
        format-icons = { default = ""; active = ""; };
      };

      clock = {
        format = "{:%a %d %b  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
      };

      tray = { icon-size = 16; spacing = 8; };

      network = {
        format-wifi = icon "f1eb";
        format-ethernet = icon "f0e8";
        format-disconnected = icon "f127";
        tooltip-format-wifi = "{essid} ({signalStrength}%)";
        tooltip-format-ethernet = "{ifname}";
      };

      wireplumber = {
        format = "{icon} {volume}%";
        format-muted = "${icon "f026"} muted";
        format-icons = [ (icon "f026") (icon "f027") (icon "f028") ];
        on-click = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
        scroll-step = 5;
      };

      backlight = {
        format = "${icon "f185"} {percent}%";
      };

      battery = {
        format = "{icon} {capacity}%";
        format-charging = "${icon "f0e7"} {capacity}%";
        format-icons = map icon [ "f244" "f243" "f242" "f241" "f240" ];
        states = { warning = 25; critical = 10; };
      };

      "custom/power" = {
        format = icon "f011";
        tooltip = false;
        on-click = "${powerMenu}";
      };
    };

    style = ''
      * {
        font-family: "${p.font}";
        font-size: 13px;
        min-height: 0;
        border: none;
      }

      window#waybar {
        background: rgba(${p.rgb p.surface}, ${toString p.opacity});
        border: 1px solid #${p.outlineVariant};
        border-radius: ${toString p.radius}px;
        color: #${p.onSurface};
      }

      tooltip {
        background: #${p.surface};
        border: 1px solid #${p.outlineVariant};
        border-radius: ${toString p.radius}px;
      }
      tooltip label { color: #${p.onSurface}; }

      /* Every module gets the same horizontal breathing room. */
      .modules-left, .modules-right { margin: 0 14px; }
      #custom-launcher, #clock, #tray, #network, #wireplumber,
      #backlight, #battery, #custom-power {
        padding: 0 6px;
      }

      #custom-launcher { color: #${p.primary}; font-size: 16px; }
      #clock { font-weight: bold; }
      #custom-power { color: #${p.error}; }

      /* Workspaces: small dots, the active one a wide yellow pill. */
      #workspaces button {
        min-width: 8px;
        min-height: 8px;
        margin: 0 3px;
        padding: 0;
        border-radius: 999px;
        background: #${p.outlineVariant};
        transition: all 200ms ease;
      }
      #workspaces button.active {
        min-width: 26px;
        background: #${p.primary};
      }
      #workspaces button:hover {
        background: #${p.tertiary};
        box-shadow: none;
      }
      #workspaces button.urgent { background: #${p.error}; }

      #wireplumber.muted, #network.disconnected { color: #${p.onSurfaceVariant}; }
      #battery.charging { color: #${p.tertiary}; }
      #battery.warning:not(.charging) { color: #${p.primary}; }
      #battery.critical:not(.charging) { color: #${p.error}; }
    '';
  };
}
