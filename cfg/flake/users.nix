{
  cfg,
  config,
  inputs,
  lib,
  rawModules,
  ...
}:
let
  # Stylix targets are Home Manager modules published under their own class, so drop the
  # class tag that would otherwise stop them from being imported here.
  stylixModule.imports = lib.mapAttrsToList (_: module: removeAttrs module [ "_class" ]) (
    removeAttrs rawModules.stylix [ "default" ]
  );
  sharedModules = [
    config.flake.modules.homeManager.default
    stylixModule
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
          pkgs =
            inputs.home-manager.inputs.nixpkgs.legacyPackages.${SYSTEM}.extend
              config.flake.overlays.default;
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
              inputs.home-manager.inputs.nixpkgs.legacyPackages.${system}.extend config.flake.overlays.default
            );
          }
        ];
      };
    };
}
