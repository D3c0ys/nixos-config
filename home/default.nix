{ config, pkgs, inputs, ... }:

{
  home.username = "gene";
  home.homeDirectory = "/home/gene";

  home.stateVersion = "26.11"; # Please read the comment before changing.

  imports = [ 
    ./nixvim.nix
    ./git.nix
    ./display/niri.nix
    ./display/foot.nix
    ./display/theme.nix
    ./display/quickshell.nix
    ./display/wallpaper.nix
    ./virtualisation.nix # VMs: virt-manager (system side in hosts/alephnull/virtualisation.nix)
    inputs.zen-browser.homeModules.beta
  ];

  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    oh-my-zsh.enable = true;
    oh-my-zsh.theme = "bureau";
    shellAliases = {
      ll = "ls -l";
      nixconf = "vim $HOME/.nix_config/";
      update = "sudo nixos-rebuild switch --flake $HOME/.nix_config/";
      pentestmode = "sudo nixos-rebuild switch --flake $HOME/.nix_config/ --specialisation pentest";
      devmode = "sudo nixos-rebuild switch --flake $HOME/.nix_config/ --specialisation dev";
    };
  };
  
  home.packages = with pkgs; [
    nerd-fonts.jetbrains-mono # neovim requires this font
    discord vesktop obsidian # vesktop: screen share works on niri (Discord's capturer cannot use DMA-BUF)
    tree
    emacs
    tmux
    claude-code
    gimp obs-studio
    vlc imv yazi zathura thunar
    p7zip
    xwayland-satellite # Niri requires this
    inputs.ytm-player.packages.${pkgs.stdenv.hostPlatform.system}.default
    man-pages
    man-pages-posix
    rnote

    # # It is sometimes useful to fine-tune packages, for example, by applying
    # # overrides. You can do that directly here, just don't forget the
    # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
    # # fonts?
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    # # You can also create simple shell scripts directly inside your
    # # configuration. For example, this adds a command 'my-hello' to your
    # # environment:
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')
  ];

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/gene/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    # EDITOR = "emacs";
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
