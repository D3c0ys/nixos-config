# Developer mode: placeholder, add your toolchains and services here.
{ config, lib, pkgs, ... }:

{
  options.modes.dev.enable = lib.mkEnableOption "developer mode";

  config = lib.mkIf config.modes.dev.enable {
    home-manager.users.gene.home.packages = with pkgs; [
      gcc
      gnumake
    ];
  };
}
