{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  cfg = config.stylix.targets.herdr-desktop;
  # Stylix's own module is what declares `stylix.enable`; without it there is nothing to theme from.
  hasStylix = options.stylix ? enable;
  appHome = "${config.xdg.configHome}/herdr-app";
  themeName = "stylix";
  jq = lib.getExe pkgs.jq;

  mkTheme =
    palette: with palette; {
      background = base00;
      foreground = base05;
      selection = base02;
      cursor = base05;
      ansi = [
        base00
        base08
        base0B
        base0A
        base0D
        base0E
        base0C
        base05
        base03
        base08
        base0B
        base0A
        base0D
        base0E
        base0C
        base07
      ];
    };
in
{
  options.stylix.targets.herdr-desktop = {
    # Not `config.lib.stylix.mkEnableTarget`: this module is also evaluated without Stylix
    # (for the README), where that library doesn't exist.
    enable = lib.mkEnableOption "theming for Herdr Desktop" // {
      default = config.stylix.autoEnable or false;
      defaultText = lib.literalExpression "config.stylix.autoEnable";
    };
  };

  config = lib.mkIf (hasStylix && config.stylix.enable && cfg.enable) (
    let
      inherit (config.stylix) fonts;
      theme = mkTheme config.lib.stylix.colors.withHashtag;

      # Herdr owns settings.json (it writes zoom, sounds, ...), so merge only the look into it.
      settings = {
        theme = themeName;
        font = fonts.monospace.name;
        ui_font = fonts.sansSerif.name;
      }
      // lib.optionalAttrs (config.stylix.polarity != "either") {
        appearance = config.stylix.polarity;
      };
    in
    {
      xdg.configFile."herdr-app/themes/${themeName}.json".text = builtins.toJSON theme;

      home.activation.herdrStylix = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        herdr_merge() {
          # herdr_merge <file> <jq filter> [jq args...]: rewrite an app-owned JSON file in place.
          local file="$1" filter="$2"
          shift 2
          [ -f "$file" ] || return 0
          local current merged
          current="$(${jq} -c . "$file" 2>/dev/null)" || return 0
          merged="$(printf '%s' "$current" | ${jq} -c "$@" "$filter")"
          if [ "$merged" != "$current" ]; then
            run sh -c 'printf "%s\n" "$1" > "$2.tmp" && mv "$2.tmp" "$2"' sh "$merged" "$file"
          fi
        }

        run mkdir -p ${lib.escapeShellArg appHome}
        [ -f ${lib.escapeShellArg "${appHome}/settings.json"} ] \
          || printf '{}\n' > ${lib.escapeShellArg "${appHome}/settings.json"}
        herdr_merge ${lib.escapeShellArg "${appHome}/settings.json"} \
          '. + $look' \
          --argjson look ${lib.escapeShellArg (builtins.toJSON settings)}

        # A theme picked in the app is kept per layout and beats settings.json, so set the main layout's.
        herdr_merge ${lib.escapeShellArg "${appHome}/layouts/.state/main.json"} \
          '.theme = $theme' --argjson theme ${lib.escapeShellArg (builtins.toJSON themeName)}
      '';
    }
  );
}
