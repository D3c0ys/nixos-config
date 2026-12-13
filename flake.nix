{
  inputs = {

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      # yinputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
	# IMPORTANT: To ensure compatibility with the latest Firefox version, use nixpkgs-unstable.
	nixpkgs.follows = "nixpkgs";
	home-manager.follows = "home-manager";
      };
    };

    ytm-player = {
      url = "github:peternaame-boop/ytm-player";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs: {
    nixosConfigurations.alephnull = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [

        ./hosts/alephnull

        home-manager.nixosModules.home-manager
        {
	  home-manager.useGlobalPkgs = true;
	  home-manager.useUserPackages = true;
	  home-manager.backupFileExtension = "bak";
	  home-manager.users.gene = import ./home;
	  home-manager.extraSpecialArgs = { inherit inputs; };
        }
 
      ];
    };
  };

}
