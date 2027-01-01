{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
{
  imports = [ wlib.wrapperModules.claude-code ];

  options = {
    keepAwakePackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.keep-awake or (pkgs.callPackage ../../pkgs/keep_awake/package.nix { });
      description = "Package providing `keep-awake` in Claude Code's runtime PATH.";
    };
  };

  config = {
    package = lib.mkDefault pkgs.claude-code;

    envDefault = {
      CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = lib.mkDefault "1";
      CLAUDE_CODE_NATIVE_CURSOR = lib.mkDefault "1";
      DISABLE_AUTOUPDATER = lib.mkDefault "1";
      DISABLE_INSTALLATION_CHECKS = lib.mkDefault "1";
      DISABLE_NON_ESSENTIAL_MODEL_CALLS = lib.mkDefault "1";
      DISABLE_TELEMETRY = lib.mkDefault "1";
    };

    flags = {
      "--agents" = lib.mkIf (config.agents == { }) (lib.mkForce false);
      "--mcp-config" = lib.mkIf (config.mcpConfig == { }) (lib.mkForce false);
      "--settings" = lib.mkIf (config.settings == { }) (lib.mkForce false);
    };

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

    passthru.tests.wrapper = pkgs.runCommand "${config.binName}-wrapper-test" { } ''
      claude=${lib.escapeShellArg "${config.wrapper}/bin/${config.binName}"}
      "$claude" --version
      grep -Fq "CLAUDE_CODE_NATIVE_CURSOR" "$claude"
      touch "$out"
    '';
  };
}
