{
  lib,
  pkgs,
  wlib,
  ...
}:
{
  imports = [ wlib.wrapperModules.ghostty ];

  config = {
    drv.meta.sourceProvenance = lib.mkDefault [
      (
        if pkgs.stdenv.hostPlatform.isDarwin then
          lib.sourceTypes.binaryNativeCode
        else
          lib.sourceTypes.fromSource
      )
    ];

    settings = {
      auto-update = lib.mkDefault "off";
      font-thicken = lib.mkDefault true;
      macos-option-as-alt = lib.mkDefault true;
      window-padding-x = lib.mkDefault 8;
      window-padding-y = lib.mkDefault 8;
    };

    runShell = [
      ''
        _ghostty_is_action=0
        for _ghostty_arg in "$@"; do
          case "$_ghostty_arg" in
            +*|--help)
              _ghostty_is_action=1
              break
              ;;
          esac
        done

        if [ "$_ghostty_is_action" -eq 0 ]; then
          _ghostty_xdg="''${XDG_CONFIG_HOME:-$HOME/.config}/ghostty"
          set -- \
            "--config-file=?$_ghostty_xdg/config" \
            "--config-file=?$_ghostty_xdg/config.ghostty" \
            ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
              "--config-file=?$HOME/Library/Application Support/com.mitchellh.ghostty/config" \
              "--config-file=?$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty" \
            ''}"$@"
        fi
      ''
    ];
  };
}
