{
  cfg,
  config,
  inputs,
  lib,
  ...
}:
{
  config.flake.nixosConfigurations =
    let
      nix-lib = import inputs.nix-lib { inherit lib; };
      users = config.flake.homeManagerUsers;
      homeManagerConfig =
        { config, ... }:
        {
          home-manager = {
            backupFileExtension = "bak";
            # Stylix's NixOS integration does this, but its NixOS module isn't imported.
            sharedModules = lib.mkIf config.home-manager.useGlobalPkgs [
              { stylix.overlays.enable = false; }
            ];
            useGlobalPkgs = true;
            useUserPackages = true;
            inherit users;
          };
          users.users = lib.mapAttrs (_: _: {
            enable = lib.mkDefault false;
            isNormalUser = true;
          }) users;
        };
      nixConfig =
        { lib, ... }:
        {
          nix.settings = {
            extra-experimental-features = [
              "flakes"
              "nix-command"
            ];
            substituters = lib.mkForce [
              "https://cache.nixos.org?priority=1"
              "https://nix-community.cachix.org?priority=2"
              "https://devenv.cachix.org?priority=3"
              "https://vicinae.cachix.org?priority=4"
            ];
            trusted-public-keys = [
              "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
              "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
              "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc="
            ];
          };
        };
      sharedModules = builtins.attrValues (config.flake.modules.nixos or { }) ++ [
        nix-lib.modules.nixos.default
        (inputs.disko + "/module.nix")
        inputs.home-manager.nixosModules.home-manager
        (inputs.sops-nix + "/modules/sops")
        homeManagerConfig
        nixConfig
        {
          nixpkgs.overlays = [
            config.flake.overlays.default
            config.flake.overlays.distros
          ];
        }
      ];
    in
    lib.mapAttrs (
      _: module:
      inputs.nixpkgs-nixos.lib.nixosSystem {
        lib = inputs.nixpkgs-nixos.lib.extend nix-lib.overlays.lib;
        modules = sharedModules ++ [ module ];
        specialArgs = {
          nixosHardwareModules = inputs.nixos-hardware.nixosModules;
        };
      }
    ) (cfg.nixos or { });

  config.perSystem = {
    nixosConfigurationBuildChecks.enable = true;
    nixosConfigurationTestChecks.enable = true;
  };
}
