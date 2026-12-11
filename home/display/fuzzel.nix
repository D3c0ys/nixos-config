{ ... }:{
  programs.fuzzel = {
    enable = true;
    settings.colors = {
      background = "fdf6e3cc";   # last 2 hex digits = opacity
      selection  = "eee8d5cc";   # highlighted row, same treatment
    };
  };
}
