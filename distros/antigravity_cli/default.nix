{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./module.nix ];

  options = {
    keepAwakePackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.keep-awake or (pkgs.callPackage ../../pkgs/keep_awake/package.nix { });
      description = "Package providing `keep-awake` in Antigravity CLI's runtime PATH.";
    };
  };

  config = {
    runtimePkgs = [
      # keep-sorted start
      config.keepAwakePackage
      pkgs.curlMinimal
      pkgs.gh
      pkgs.jq
      pkgs.mermaid-cli
      pkgs.ripgrep
      pkgs.uutils-coreutils-noprefix
      pkgs.uutils-findutils
      pkgs.which
      # keep-sorted end
    ];

    settings = {
      useTerminalCursor = lib.mkDefault true;
    };
  };
}
