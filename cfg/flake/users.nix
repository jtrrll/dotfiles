{
  cfg,
  config,
  inputs,
  lib,
  ...
}:
let
  sharedModules = [
    config.flake.modules.homeManager.default
    (import inputs.nix-lib { inherit lib; }).modules.homeManager.default
    inputs.stylix.homeModules.stylix
    inputs.vicinae.homeManagerModules.default
  ];
in
{
  config.flake = {
    homeManagerUsers = lib.mapAttrs (_: module: {
      _class = "homeManager";
      imports = sharedModules ++ [ module ];
    }) (cfg.homeManager or { });

    homeConfigurations =
      let
        ### start "impure" ###
        HOME = builtins.getEnv "HOME";
        SYSTEM = builtins.currentSystem;
        USER = builtins.getEnv "USER";
        ### end "impure" ###
      in
      lib.mapAttrs (
        _: user:
        inputs.home-manager.lib.homeManagerConfiguration {
          modules = [
            user
            {
              home = {
                homeDirectory = HOME;
                username = USER;
              };
            }
          ];
          pkgs = inputs.home-manager.inputs.nixpkgs.legacyPackages.${SYSTEM}.extend (
            lib.composeExtensions config.flake.overlays.default config.flake.overlays.distros
          );
        }
      ) config.flake.homeManagerUsers;
  };

  config.perSystem =
    { lib, system, ... }:
    {
      homeConfigurationBuildChecks = {
        enable = true;
        extraModules = [
          {
            _module.args.pkgs = lib.mkForce (
              inputs.home-manager.inputs.nixpkgs.legacyPackages.${system}.extend (
                lib.composeExtensions config.flake.overlays.default config.flake.overlays.distros
              )
            );
          }
        ];
      };
    };
}
