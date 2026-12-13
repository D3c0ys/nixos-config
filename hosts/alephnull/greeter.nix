{ config, pkgs, ... }:
# Login screen: greetd + a Quickshell greeter (replaces GDM).
#
# At boot greetd runs, as the `greeter` user, a stripped-down niri (no
# keybinds, no apps) whose only job is to show the Quickshell login screen.
# Log in → greetd starts your real session (niri-session), and the greeter's
# niri quits.
#
# The login screen's QML is ../../home/display/greeter/. It's built into the
# Nix store together with pieces of the main shell (Theme, components, the
# glass-shatter effect), so it looks like the lock screen. The `greeter` user
# can't read your home folder, so this has to be a store copy: edits need a
# rebuild, unlike the main shell.
#
# If the login screen ever breaks: boot the previous generation from the
# systemd-boot menu, or log in on a text console (Ctrl+Alt+F2).
let
  shellSrc = ../../home/display/quickshell;
  niri = config.programs.niri.package;

  # The login screen's background (blurred and dimmed by the greeter).
  wallpaper = ../../home/display/wallpapers/117358177_p0.png;

  # The greeter's Quickshell config, assembled: its own files plus the shared
  # look from the main shell. Same folder layout as the main shell, so the
  # `import qs.config` / `qs.components` / `qs.modules.lock` lines just work.
  greeterConfig = pkgs.runCommand "quickshell-greeter" { } ''
    cp -r ${../../home/display/greeter} $out
    chmod -R u+w $out
    mkdir -p $out/config $out/modules/lock
    cp ${shellSrc}/config/Theme.qml $out/config/
    cp -r ${shellSrc}/components $out/components
    cp ${shellSrc}/modules/lock/Shatter.qml $out/modules/lock/
    cp ${wallpaper} $out/wallpaper.png
  '';

  # niri for the login screen only: your keyboard, touchpad, screen scale and
  # cursor, and nothing else. Checked with `niri validate` at build time.
  niriConfig = pkgs.runCommand "greeter-niri.kdl" { nativeBuildInputs = [ niri ]; } ''
    cat > $out <<'EOF'
    input {
        keyboard {
            xkb {
                layout "us,th"
            }
            repeat-delay 300
            repeat-rate 40
        }
        touchpad {
            tap
            natural-scroll
            accel-speed 0.3
        }
    }

    output "eDP-1" {
        scale 2
    }

    cursor {
        xcursor-theme "Bibata-Modern-Classic"
        xcursor-size 24
    }

    hotkey-overlay {
        skip-at-startup
    }

    gestures {
        hot-corners {
            off
        }
    }

    // For the greeter: the exact session command to start on login.
    environment {
        QS_GREETER_SESSION "${niri}/bin/niri-session"
    }

    // No app can be opened here; the only bind switches keyboard layout.
    binds {
        Mod+Space { switch-layout "next"; }
    }

    spawn-at-startup "${pkgs.quickshell}/bin/qs" "-p" "${greeterConfig}"
    EOF
    niri validate --config $out
  '';
in
{
  services.greetd = {
    enable = true;
    settings.default_session = {
      user = "greeter";
      # XCURSOR_PATH: the greeter user has no cursor theme of its own.
      command = "${pkgs.coreutils}/bin/env XCURSOR_PATH=${pkgs.bibata-cursors}/share/icons ${niri}/bin/niri --config ${niriConfig}";
    };
  };

  # A home for the greeter user (normally /var/empty), where Quickshell can
  # keep its cache and logs.
  users.users.greeter = {
    home = "/var/lib/greeter";
    createHome = true;
  };

  # The shell's font, system-wide, so the greeter user has it too
  # (your own copy comes from home/display/quickshell.nix).
  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

  # Unlock GNOME Keyring with your login password, as GDM did.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
}
