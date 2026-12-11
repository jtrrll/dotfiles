{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
{
  imports = [ wlib.wrapperModules.opencode ];

  options = {
    cliSettings = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "JSON"; };
      default = { };
      description = "OpenCode 2 CLI settings loaded via `OPENCODE_CLI_CONFIG_CONTENT`.";
    };

    keepAwakePackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.keep-awake or (pkgs.callPackage ../../pkgs/keep_awake/package.nix { });
      description = "Package providing `keep-awake` in OpenCode's runtime PATH.";
    };
  };

  config = {
    package = lib.mkDefault pkgs.opencode;

    passthru = lib.optionalAttrs (config.package ? jsonschema) {
      inherit (config.package) jsonschema;
    };

    envDefault = {
      OPENCODE_DISABLE_FREE_MODELS = lib.mkDefault "1";
      OPENCODE_CONFIG = lib.mkForce null;
      OPENCODE_TUI_CONFIG = lib.mkForce null;
    };

    constructFiles.opencodeCliConfig = {
      relPath = "${config.binName}-cli-config.json";
      content = builtins.toJSON config.cliSettings;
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

    settings = {
      autoupdate = lib.mkDefault false;
      permission = {
        external_directory = {
          "/nix/store/**" = lib.mkDefault "allow";
          "/tmp/**" = lib.mkDefault "allow";
        };
        edit = {
          "/nix/store/**" = lib.mkDefault "deny";
        };
      };
      share = lib.mkDefault "disabled";
    };

    cliSettings = {
      cursor = {
        style = lib.mkDefault "line";
        blinking = lib.mkDefault true;
      };
      tabs.enabled = lib.mkDefault false;
    };

    runShell = [
      ''
        _opencode_cfg_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
        _opencode_base_cfg=${lib.escapeShellArg config.constructFiles.opencodeConfig.path}
        _opencode_base_cli=${lib.escapeShellArg config.constructFiles.opencodeCliConfig.path}

        if [ -z "''${OPENCODE_CONFIG:-}" ]; then
          if [ -r "$_opencode_cfg_dir/opencode.json" ]; then
            _opencode_tmp="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}/opencode-distro-config-''${USER:-$(id -u)}"
            mkdir -p "$_opencode_tmp"
            _opencode_merged="$_opencode_tmp/opencode.json"
            if ${lib.getExe pkgs.jq} -s '.[0] * .[1]' "$_opencode_base_cfg" "$_opencode_cfg_dir/opencode.json" > "$_opencode_merged.$$" 2>/dev/null; then
              mv -f "$_opencode_merged.$$" "$_opencode_merged"
              export OPENCODE_CONFIG="$_opencode_merged"
            else
              rm -f "$_opencode_merged.$$"
              export OPENCODE_CONFIG="$_opencode_base_cfg"
            fi
          else
            export OPENCODE_CONFIG="$_opencode_base_cfg"
          fi
        fi

        if [ -z "''${OPENCODE_CLI_CONFIG_CONTENT:-}" ]; then
          if [ -r "$_opencode_cfg_dir/cli.json" ]; then
            if _opencode_cli_merged="$(${lib.getExe pkgs.jq} -c -s '.[0] * .[1]' "$_opencode_base_cli" "$_opencode_cfg_dir/cli.json" 2>/dev/null)"; then
              export OPENCODE_CLI_CONFIG_CONTENT="$_opencode_cli_merged"
            else
              export OPENCODE_CLI_CONFIG_CONTENT="$(cat "$_opencode_base_cli")"
            fi
          else
            export OPENCODE_CLI_CONFIG_CONTENT="$(cat "$_opencode_base_cli")"
          fi
        fi
      ''
    ];
  };
}
