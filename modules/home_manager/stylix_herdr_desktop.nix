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
      inherit (config.lib.stylix) colors;
      inherit (config.stylix) fonts;

      theme = {
        background = colors.withHashtag.base00;
        foreground = colors.withHashtag.base05;
        selection = colors.withHashtag.base02;
        cursor = colors.withHashtag.base05;
        ansi = with colors.withHashtag; [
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
        settings=${lib.escapeShellArg "${appHome}/settings.json"}
        run mkdir -p "$(dirname "$settings")"
        if [ -f "$settings" ]; then
          current="$(${lib.getExe pkgs.jq} -c . "$settings" 2>/dev/null || echo '{}')"
        else
          current='{}'
        fi
        merged="$(printf '%s' "$current" | ${lib.getExe pkgs.jq} --argjson look ${lib.escapeShellArg (builtins.toJSON settings)} '. + $look')"
        if [ "$merged" != "$current" ] || [ ! -f "$settings" ]; then
          run sh -c 'printf "%s\n" "$1" > "$2.tmp" && mv "$2.tmp" "$2"' sh "$merged" "$settings"
        fi
      '';
    }
  );
}
