{ ... }:
{
  programs.foot = {
    enable = true;
    server.enable = true;   # runs `foot --server` as a systemd user service

    settings = {
      main = {
	font = "jetbrainsmono nerd font:size=11";
	pad = "8x8";                 # inner padding (pixels) around the text
      };
      scrollback.lines = 10000;
      mouse.hide-when-typing = "yes";
      colors-dark.alpha = 0.85;           # background opacity (1.0 = opaque)
    };
  };
}
