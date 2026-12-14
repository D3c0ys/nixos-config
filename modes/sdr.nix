# SDR mode: HackRF support and radio software.
{ config, lib, pkgs, ... }:

{
  options.modes.sdr.enable = lib.mkEnableOption "SDR mode (HackRF + radio tools)";

  config = lib.mkIf config.modes.sdr.enable {
    # udev rules so the HackRF is usable without root (plugdev group).
    hardware.hackrf.enable = true;
    users.users.gene.extraGroups = [ "plugdev" ];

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
