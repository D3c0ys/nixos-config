{ pkgs, ... }:{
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
