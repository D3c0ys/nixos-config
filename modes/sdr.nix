# SDR mode: HackRF support and radio software.
{ config, lib, pkgs, ... }:

{
  options.modes.sdr.enable = lib.mkEnableOption "SDR mode (HackRF + radio tools)";

  config = lib.mkIf config.modes.sdr.enable {
    # udev rules so the HackRF is usable without root (plugdev group).
    hardware.hackrf.enable = true;
    users.users.gene.extraGroups = [ "plugdev" ];

    # Quickshell palette: dark purple frame, purple accent.
    modes.theme = { bg = "#12061f"; surface = "#221135"; accent = "#b57bff"; };

    home-manager.users.gene.home.packages = with pkgs; [
      hackrf
      gqrx
      # sdrpp
      gpredict
      direwolf
      netcat
    ];
  };
}
