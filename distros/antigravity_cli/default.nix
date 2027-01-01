{
  lib,
  pkgs,
  ...
}:
{
  imports = [ ../../modules/wrapper/antigravity_cli.nix ];

  config = {
    runtimePkgs = [
      # keep-sorted start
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
