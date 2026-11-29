{
  description = "sun's NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Tracks ahead of stable. Used for the handful of packages where the stable
    # channel lags badly (claude-code ships several versions a week).
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Desktop shell (bar, launcher, notifications, lock screen, wallpaper,
    # wallpaper-based theming). Not following our nixpkgs on purpose: it pins
    # its own quickshell build, and that combination is what upstream tests.
    caelestia.url = "github:caelestia-dots/shell";

    claude-desktop = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Google Antigravity (2.0 app, IDE, agy CLI): prebuilt binaries in an FHS env,
    # bumped daily upstream. Keeps its own nixpkgs, the combination its CI tests.
    antigravity.url = "github:jacopone/antigravity-nix";
  };

  outputs =
    { nixpkgs, home-manager, ... }@inputs:
    let
      system = "x86_64-linux";

      # Exposes the unstable package set as `pkgs.unstable.*`, so individual
      # packages can be pulled forward without moving the whole system.
      unstableOverlay = final: prev: {
        unstable = import inputs.nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };
      };
    in
    {
      nixosConfigurations.nixos-desktop = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/nixos-desktop
          { nixpkgs.overlays = [ unstableOverlay ]; }
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "hm-backup";
              extraSpecialArgs = { inherit inputs; };
              users.sun = import ./home/sun;
            };
          }
        ];
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;
    };
}
