{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
let
  settingsRelPath = "share/${config.binName}-distro-config/settings.json";
  settingsPlaceholder = "${placeholder config.outputName}/${settingsRelPath}";
in
{
  imports = [ wlib.modules.default ];

  options = {
    settings = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "JSON"; };
      default = { };
      description = "Antigravity CLI settings merged beneath `~/.gemini/antigravity-cli/settings.json` and passed via `--settings`.";
    };
  };

  config = {
    package = lib.mkDefault pkgs.antigravity-cli;

    constructFiles.antigravityCliSettings = {
      relPath = settingsRelPath;
      content = builtins.toJSON config.settings;
    };

    runShell = lib.mkIf (config.settings != { }) [
      ''
        _agy_skip_settings=0
        for _agy_arg in "$@"; do
          case "$_agy_arg" in
            --settings|--settings=*|-h|--help|--version)
              _agy_skip_settings=1
              break
              ;;
            acp|agent|agents|changelog|conversations|help|install|mcp|mic-serve|models|plugin|plugins|remote-control|update)
              _agy_skip_settings=1
              break
              ;;
            --)
              break
              ;;
          esac
        done

        if [ "$_agy_skip_settings" -eq 0 ]; then
          _agy_base_cfg=${lib.escapeShellArg settingsPlaceholder}
          _agy_user_cfg="$HOME/.gemini/antigravity-cli/settings.json"
          if [ -r "$_agy_user_cfg" ]; then
            _agy_runtime_dir="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}"
            _agy_tmp="''${_agy_runtime_dir%/}/agy-distro-config-''${USER:-$(id -u)}"
            mkdir -p "$_agy_tmp"
            _agy_merged="$_agy_tmp/settings.json"
            if _agy_merged_json="$(${lib.getExe pkgs.jq} -c -s '.[0] * .[1]' "$_agy_base_cfg" "$_agy_user_cfg" 2>/dev/null)"; then
              printf '%s\n' "$_agy_merged_json" > "$_agy_merged.$$"
              mv -f "$_agy_merged.$$" "$_agy_merged"
              set -- --settings "$_agy_merged" "$@"
            else
              set -- --settings "$_agy_base_cfg" "$@"
            fi
          else
            set -- --settings "$_agy_base_cfg" "$@"
          fi
        fi
      ''
    ];

    passthru.tests.wrapper = pkgs.runCommand "${config.binName}-wrapper-test" { } ''
      agy=${lib.escapeShellArg "${config.wrapper}/bin/${config.binName}"}
      base_cfg=${lib.escapeShellArg "${config.wrapper}/${settingsRelPath}"}
      "$agy" --version
      "$agy" acp --help >/dev/null
      ${lib.getExe pkgs.jq} -e 'type == "object"' "$base_cfg" >/dev/null
      ${lib.optionalString (config.settings.useTerminalCursor or false) ''
        ${lib.getExe pkgs.jq} -e '.useTerminalCursor == true' "$base_cfg" >/dev/null
      ''}
      touch "$out"
    '';
  };
}
