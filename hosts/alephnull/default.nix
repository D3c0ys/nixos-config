{ config, lib, pkgs, ... }:

{
  imports =
    [
      ./hardware-configuration.nix
      ./greeter.nix   # login screen: greetd + Quickshell greeter
      ./virtualisation.nix   # VMs: QEMU/KVM + libvirt (GUI in home/virtualisation.nix)
      ../../modes     # switchable feature sets (SDR / pentest / dev)
    ];

  # Each specialisation is the base system plus one or more modes. They show
  # up as extra boot entries and can be switched to at runtime:
  #   sudo nixos-rebuild switch --flake .#alephnull --specialisation sdr
  #   sudo nixos-rebuild switch --flake .#alephnull     # back to base
  specialisation = {
    sdr.configuration     = { modes.sdr.enable = true; };
    pentest.configuration = { modes.pentest.enable = true; };
    dev.configuration     = { modes.dev.enable = true; };
  };

  boot.initrd.luks.devices."cryptroot" = {
    device = "/dev/disk/by-uuid/494a6636-e49f-410e-80d4-6276913b8780";
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.resumeDevice = "/dev/vg/swap";  # optional: hibernation into the 32G swap
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  networking.hostName = "alephnull"; # Define your hostname.

  networking.networkmanager.enable = true;
  time.timeZone = "Asia/Bangkok";

  # Needed by the Quickshell bar: battery level/charging/time left (UPower)
  # and bluetooth state/toggle (BlueZ).
  services.upower.enable = true;
  hardware.bluetooth.enable = true;

  # Power profiles (performance / balanced / power-saver) for the battery
  # panel's Performance / Power saving / Adaptive modes.
  services.power-profiles-daemon.enable = true;

  # Tap Super on its own → the Quickshell dashboard. niri can't bind a lone
  # modifier, so keyd turns a Super *tap* into F13 (niri sees it as XF86Tools,
  # bound in config.kdl). Held with another key, Super is a normal Super.
  # overload_tap_timeout: a Super held longer than 300 ms is never a tap, so
  # e.g. Super + mouse-drag (which keyd can't see) doesn't open the panel.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        global.overload_tap_timeout = 300;
        main = {
          leftmeta = "overload(meta, f13)";
          rightmeta = "overload(meta, f13)";
        };
      };
    };
  };

  fonts = {
    packages = with pkgs; [
      inter                 # Latin UI font
      jetbrains-mono
      noto-fonts            # includes Noto Sans Thai / Noto Serif Thai
    ];

    fontconfig.defaultFonts = {
      sansSerif = [ "Inter" "Noto Sans Thai" ];
      serif     = [ "Noto Serif" "Noto Serif Thai" ];
      monospace = [ "JetBrains Mono" "Noto Sans Thai" ];
    };
  };

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  services.xserver.enable = true;
  # Login screen: greetd + Quickshell greeter, in ./greeter.nix (was GDM).
  # services.desktopManager.gnome.enable = true;
  programs.niri.enable = true;

  # PAM service for the Quickshell lock screen (services/Lock.qml checks your
  # password through it). Same rules as swaylock's: your user password.
  security.pam.services.qs-lock = { };
  services.displayManager.defaultSession = "niri"; # (GDM-era setting; greetd starts niri-session itself)

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  nixpkgs.config.allowUnfree = true;

  programs.zsh.enable = true;
  users.users.gene = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ]; # Enable ‘sudo’ for the user.
    shell = pkgs.zsh;
  };
  environment.pathsToLink = [ "/share/zsh" ];

  programs.firefox.enable = true;

  # environment.systemPackages = with pkgs; [ wget git ];

  documentation = {
    man.enable = true;            # the man command + pages from installed packages
    dev.enable = true;            # Linux/POSIX man pages (sections 2, 3)
    man.cache.enable = true;    # search index for man -k / apropos
    nixos.enable = true;          # man configuration.nix
  };

  # services.openssh.enable = true;
  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  system.stateVersion = "26.11"; # Did you read the comment?

}

