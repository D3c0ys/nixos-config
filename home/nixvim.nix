{ inputs, ... }:{
  imports = [ inputs.nixvim.homeModules.nixvim ];

  programs.nixvim = {
    enable = true;
    nixpkgs.source = inputs.nixpkgs;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;

    opts = {
      number = true;
      relativenumber = true;
      shiftwidth = 2;
    };

    colorschemes.catppuccin = {
      enable = true;
      settings.transparent_background = true;
    };
    plugins.neo-tree.enable = true;

    keymaps = [
      {
        mode = "n";
        key = "<C-t>";
        action = "<cmd>Neotree toggle<CR>";
        options = {
          desc = "Toggle file tree";
          silent = true;
        };
      }
    ];
  };
}
