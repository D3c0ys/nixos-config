{ config, pkgs, inputs, ... }:
{
  imports = [ inputs.noctalia.homeModules.default ];
  programs.foot = {
    enable = true;
    server.enable = true;   # runs `foot --server` as a systemd user service

    settings = {
      main = {
	font = "JetBrainsMono Nerd Font:size=11";
	pad = "8x8";                 # inner padding (pixels) around the text
      };
      scrollback.lines = 10000;
      mouse.hide-when-typing = "yes";
      colors-dark.alpha = 0.95;           # background opacity (1.0 = opaque)
    };
  };

  programs.fuzzel = {
    enable = true;
    settings.colors = {
      background = "fdf6e3cc";   # last 2 hex digits = opacity
      selection  = "eee8d5cc";   # highlighted row, same treatment
    };
  };

  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
    gtk.enable = true;    # also apply to GTK apps
  };

  gtk = {
    enable = true;
    theme = { package = pkgs.adw-gtk3; name = "adw-gtk3-dark"; };
  };
}
