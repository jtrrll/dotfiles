{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
let
  renderedSettings =
    if config.settings == { } then
      ""
    else
      wlib.generators.toKdl (_: {
        version = 1;
        content = config.settings;
      });

  configDirRel = "share/${config.binName}-distro-config";
  configDirPlaceholder = "${placeholder config.outputName}/${configDirRel}";

  baseConfigContent = lib.concatStringsSep "\n" (
    lib.filter (s: s != "") [
      renderedSettings
      config.extraConfig
    ]
  );

  standaloneConfigContent = lib.concatStringsSep "\n" (
    lib.filter (s: s != "") [
      baseConfigContent
      ''layout_dir "${configDirPlaceholder}/layouts"''
    ]
  );
in
{
  imports = [ wlib.modules.default ];

  options = {
    settings = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "KDL"; };
      default = { };
      description = "Zellij settings serialized to KDL v1 in `config.kdl`.";
    };

    extraConfig = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = "Extra KDL lines appended to `config.kdl`.";
    };

    layouts = lib.mkOption {
      type = lib.types.attrsOf lib.types.lines;
      default = { };
      description = "Zellij KDL layouts written to `layouts/<name>.kdl`.";
    };

    themes = lib.mkOption {
      type = lib.types.attrsOf lib.types.lines;
      default = { };
      description = "Zellij KDL themes written to `themes/<name>.kdl`.";
    };
  };

  config = {
    package = lib.mkDefault pkgs.zellij;

    constructFiles = {
      zellijBaseConfig = {
        relPath = "${configDirRel}/base-config.kdl";
        content = baseConfigContent;
      };
      zellijConfig = {
        relPath = "${configDirRel}/config.kdl";
        content = standaloneConfigContent;
      };
    }
    // lib.mapAttrs' (
      name: content:
      lib.nameValuePair "zellijLayout_${name}" {
        relPath = "${configDirRel}/layouts/${name}.kdl";
        inherit content;
      }
    ) config.layouts
    // lib.mapAttrs' (
      name: content:
      lib.nameValuePair "zellijTheme_${name}" {
        relPath = "${configDirRel}/themes/${name}.kdl";
        inherit content;
      }
    ) config.themes;

    passthru.tests.layout-dir = pkgs.runCommand "${config.binName}-layout-dir-test" { } ''
      unset ZELLIJ_CONFIG_DIR ZELLIJ_CONFIG_FILE
      export USER=testuser
      zellij=${lib.escapeShellArg "${config.wrapper}/bin/${config.binName}"}
      base_dir=${lib.escapeShellArg "${config.wrapper}/${configDirRel}"}

      run_case() {
        case_dir="$PWD/$1"
        mkdir -p "$case_dir/home" "$case_dir/config" "$case_dir/cache" "$case_dir/data" "$case_dir/runtime"
        export HOME="$case_dir/home"
        export XDG_CONFIG_HOME="$case_dir/config"
        export XDG_CACHE_HOME="$case_dir/cache"
        export XDG_DATA_HOME="$case_dir/data"
        export XDG_RUNTIME_DIR="$case_dir/runtime"
      }

      # 1. No user config dir: standalone config.kdl sets layout_dir to store layouts.
      run_case standalone
      check_output="$("$zellij" setup --check)"
      grep -Fq "[CONFIG FILE]: Well defined." <<< "$check_output"
      grep -Fq "[LAYOUT DIR]: \"$base_dir/layouts\"" <<< "$check_output"
      grep -Fq "layout_dir \"$base_dir/layouts\"" "$base_dir/config.kdl"

      # 2. User config dir with config.kdl (no layout_dir): merged config sets layout_dir to merged layouts.
      run_case merged-with-config
      mkdir -p "$XDG_CONFIG_HOME/zellij"
      printf 'show_startup_tips false\n' > "$XDG_CONFIG_HOME/zellij/config.kdl"
      check_output="$("$zellij" setup --check)"
      merged="$XDG_RUNTIME_DIR/zellij-distro-config-$USER"
      grep -Fq "[CONFIG FILE]: Well defined." <<< "$check_output"
      grep -Fq "[LAYOUT DIR]: \"$merged/layouts\"" <<< "$check_output"
      grep -Fq "layout_dir \"$merged/layouts\"" "$merged/config.kdl"

      # 3. User config dir without config.kdl: merged config still writes layout_dir to merged layouts.
      run_case merged-without-config
      mkdir -p "$XDG_CONFIG_HOME/zellij/layouts"
      printf 'layout { pane; }\n' > "$XDG_CONFIG_HOME/zellij/layouts/custom.kdl"
      check_output="$("$zellij" setup --check)"
      merged="$XDG_RUNTIME_DIR/zellij-distro-config-$USER"
      grep -Fq "[CONFIG FILE]: Well defined." <<< "$check_output"
      grep -Fq "[LAYOUT DIR]: \"$merged/layouts\"" <<< "$check_output"
      grep -Fq "layout_dir \"$merged/layouts\"" "$merged/config.kdl"
      [ -e "$merged/layouts/custom.kdl" ]

      # 4. User config.kdl explicitly sets layout_dir: user setting takes precedence.
      run_case user-override
      mkdir -p "$XDG_CONFIG_HOME/zellij"
      printf 'layout_dir "/custom/layouts"\n' > "$XDG_CONFIG_HOME/zellij/config.kdl"
      check_output="$("$zellij" setup --check)"
      grep -Fq "[CONFIG FILE]: Well defined." <<< "$check_output"
      grep -Fq '[LAYOUT DIR]: "/custom/layouts"' <<< "$check_output"

      touch "$out"
    '';

    runShell = [
      ''
        _zellij_explicit_cfg=0
        for _zellij_arg in "$@"; do
          case "$_zellij_arg" in
            -c|--config|--config=*|--config-dir|--config-dir=*)
              _zellij_explicit_cfg=1
              break
              ;;
          esac
        done

        if [ "$_zellij_explicit_cfg" -eq 0 ] && [ -z "''${ZELLIJ_CONFIG_DIR:-}" ] && [ -z "''${ZELLIJ_CONFIG_FILE:-}" ]; then
          _zellij_base_dir=${lib.escapeShellArg configDirPlaceholder}
          _zellij_user_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/zellij"

          if [ -d "$_zellij_user_dir" ]; then
            _zellij_runtime_dir="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}"
            _zellij_merged="''${_zellij_runtime_dir%/}/zellij-distro-config-''${USER:-$(id -u)}"
            mkdir -p "$_zellij_merged/layouts" "$_zellij_merged/themes"

            _zellij_merged_kdl="''${_zellij_merged//\\/\\\\}"
            _zellij_merged_kdl="''${_zellij_merged_kdl//\"/\\\"}"
            {
              if [ -r "$_zellij_user_dir/config.kdl" ]; then
                cat "$_zellij_user_dir/config.kdl"
                printf '\n'
              fi
              cat "$_zellij_base_dir/base-config.kdl"
              printf '\nlayout_dir "%s/layouts"\n' "$_zellij_merged_kdl"
            } > "$_zellij_merged/config.kdl.$$"
            mv -f "$_zellij_merged/config.kdl.$$" "$_zellij_merged/config.kdl"

            for _zellij_sub in layouts themes; do
              for _zellij_item in "$_zellij_merged/$_zellij_sub"/*; do
                [ -L "$_zellij_item" ] || continue
                _zellij_name="$(basename "$_zellij_item")"
                if [ ! -e "$_zellij_base_dir/$_zellij_sub/$_zellij_name" ] && [ ! -e "$_zellij_user_dir/$_zellij_sub/$_zellij_name" ]; then
                  rm -f "$_zellij_item"
                fi
              done
              if [ -d "$_zellij_base_dir/$_zellij_sub" ]; then
                for _zellij_item in "$_zellij_base_dir/$_zellij_sub"/*; do
                  [ -e "$_zellij_item" ] && ln -sfn "$_zellij_item" "$_zellij_merged/$_zellij_sub/$(basename "$_zellij_item")"
                done
              fi
              if [ -d "$_zellij_user_dir/$_zellij_sub" ]; then
                for _zellij_item in "$_zellij_user_dir/$_zellij_sub"/*; do
                  [ -e "$_zellij_item" ] && ln -sfn "$_zellij_item" "$_zellij_merged/$_zellij_sub/$(basename "$_zellij_item")"
                done
              fi
            done

            for _zellij_sub in keybinds plugins; do
              if [ -d "$_zellij_user_dir/$_zellij_sub" ]; then
                ln -sfn "$_zellij_user_dir/$_zellij_sub" "$_zellij_merged/$_zellij_sub"
              else
                rm -f "$_zellij_merged/$_zellij_sub"
              fi
            done

            export ZELLIJ_CONFIG_DIR="$_zellij_merged"
          else
            export ZELLIJ_CONFIG_DIR="$_zellij_base_dir"
          fi
        fi
      ''
    ];
  };
}
