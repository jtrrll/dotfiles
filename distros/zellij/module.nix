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

  configContent = lib.concatStringsSep "\n" (
    lib.filter (s: s != "") [
      renderedSettings
      config.extraConfig
    ]
  );

  configDirRel = "share/${config.binName}-distro-config";
  configDirPlaceholder = "${placeholder config.outputName}/${configDirRel}";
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
      zellijConfig = {
        relPath = "${configDirRel}/config.kdl";
        content = configContent;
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
            _zellij_merged="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}/zellij-distro-config-''${USER:-$(id -u)}"
            mkdir -p "$_zellij_merged/layouts" "$_zellij_merged/themes"

            if [ -r "$_zellij_user_dir/config.kdl" ]; then
              {
                cat "$_zellij_base_dir/config.kdl"
                printf '\n'
                cat "$_zellij_user_dir/config.kdl"
              } > "$_zellij_merged/config.kdl.$$"
              mv -f "$_zellij_merged/config.kdl.$$" "$_zellij_merged/config.kdl"
            else
              ln -sfn "$_zellij_base_dir/config.kdl" "$_zellij_merged/config.kdl"
            fi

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
