{
  description = "maurerf's personal NixOS and nix-darwin flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    simple-nixos-mailserver = {
      url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Private repo: its home-manager module registers the pinned Pocock skills (home ADR 0002); learn-t9a follows it.
    home.url = "git+https://github.com/maurerf/home?ref=main";

    # Private repo: locked with the operator's GitHub login, copied to the VPS with `nix flake archive` (docs/t9a-tutor.md).
    learn-t9a = {
      url = "git+https://github.com/maurerf/learn-t9a?ref=master";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home.follows = "home";
    };

    # Private repo, fetched like learn-t9a (docs/gfh-game.md).
    gfh-game = {
      url = "git+https://github.com/maurerf/gfh-game?ref=main";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home.follows = "home";
    };
  };

  outputs = inputs @ { self, nixpkgs, home-manager, simple-nixos-mailserver, nix-darwin, learn-t9a, home, ... }:
  let
    nixosSystem = "x86_64-linux";
    darwinSystem = "aarch64-darwin";
    vpsModules = [
      ./machines/vps.nix
      ./hardware/vultr-vps.nix
      simple-nixos-mailserver.nixosModules.mailserver
      home-manager.nixosModules.home-manager
      {
        system.configurationRevision = self.rev or null;
        home-manager.useGlobalPkgs = true;
        home-manager.users.fdm = ./profiles/home-vps.nix;
      }
    ];
  in 
  {
    nixosConfigurations = {
      "vps" = nixpkgs.lib.nixosSystem {
        system = nixosSystem;
        specialArgs = { inherit inputs; };
        modules = vpsModules;
      };
      "vps-fredy-bootstrap" = nixpkgs.lib.nixosSystem {
        system = nixosSystem;
        specialArgs = { inherit inputs; };
        modules = vpsModules ++ [ { services.fredy.bootstrapOnly = true; } ];
      };
      "desktop-pc" = nixpkgs.lib.nixosSystem {
        system = nixosSystem;
        specialArgs = { inherit inputs; };
        modules = [
          ./machines/desktop-pc.nix
          ./hardware/desktop-pc.nix
          home-manager.nixosModules.home-manager
          {
            system.configurationRevision = self.rev or null;
            home-manager.useGlobalPkgs = true;
            home-manager.users.fdm = ./profiles/home-desktop-pc.nix;
            home-manager.sharedModules = [ home.homeManagerModules.default ];
          }
        ];
      };
    };

    darwinConfigurations = {
      "m2-macbook-air" = nix-darwin.lib.darwinSystem {
        system = darwinSystem;
        modules = [
          ./machines/m2-macbook-air.nix
          home-manager.darwinModules.home-manager
          {
            system.configurationRevision = self.rev or null;
            home-manager.useGlobalPkgs = true;
            home-manager.users.fdm = ./profiles/home-darwin.nix;
            home-manager.sharedModules = [ home.homeManagerModules.default ];
          }
        ];
      };
    };
  };
}
