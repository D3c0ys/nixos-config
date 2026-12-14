# Developer mode: placeholder, add your toolchains and services here.
{ config, lib, pkgs, ... }:

{
  options.modes.dev.enable = lib.mkEnableOption "developer mode";

  config = lib.mkIf config.modes.dev.enable {
    # Quickshell palette: dark blue frame, blue accent.
    modes.theme = { bg = "#050d1f"; surface = "#0f1e36"; accent = "#4d9fff"; };

    home-manager.users.gene.home.packages = with pkgs; [
      gcc
      gnumake
    ];
  };
}
