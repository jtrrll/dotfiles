{
  config,
  lib,
  pkgs,
  ...
}:
let
  claudeAgent =
    if config.programs.claude-code.enable && config.programs.claude-code.package != null then
      config.programs.claude-code.finalPackage
    else
      null;

  agyAgent =
    if config.programs.antigravity-cli.enable && config.programs.antigravity-cli.package != null then
      config.programs.antigravity-cli.package
    else
      null;

  usesDefaultAgents = claudeAgent == pkgs.claude-code && agyAgent == pkgs.antigravity-cli;

  # Herdr's terminals follow Ghostty's colors; Stylix only themes the app around them.
  ghosttyTheme =
    let
      ghostty = config.programs.ghostty;
      name = lib.findFirst (n: ghostty.themes ? ${n}) null (lib.toList (ghostty.settings.theme or [ ]));
    in
    lib.optionalAttrs (ghostty.enable && name != null) (ghostty.themes.${name} or { });
  # Ghostty settings can be repeated, so Home Manager stores them as lists; the last one wins.
  lastOf = value: if lib.isList value then lib.last value else value;
  ghosttyPalette = lib.listToAttrs (
    map (
      entry:
      let
        parts = lib.splitString "=" entry;
      in
      lib.nameValuePair (lib.elemAt parts 0) (lib.elemAt parts 1)
    ) (ghosttyTheme.palette or [ ])
  );

  herdrPkg =
    if usesDefaultAgents then
      pkgs.herdr-desktop
    else
      pkgs.herdr-desktop.wrap {
        chat.agents = lib.mkForce (
          lib.optionalAttrs (claudeAgent != null) { claude = claudeAgent; }
          // lib.optionalAttrs (agyAgent != null) { agy = agyAgent; }
        );
      };
in
{
  config = {
    # What Herdr derives for its own UI from an all-Catppuccin Mocha theme (read back with theme()), so
    # the app around the terminals looks the same as it did before the terminals followed Ghostty.
    stylix.targets.herdr-desktop.chromeColors = {
      accent = "#89b4fa";
      accent_foreground = "#1e1e2e";
      blocked = "#f38ba8";
      border = "#ffffff18";
      canvas = "#191927";
      chrome = "#14141f";
      dim = "#6d6d77";
      done = "#89b4fa";
      foreground = "#eeeeef";
      hover = "#ffffff0e";
      idle = "#6d6d77";
      input = "#ffffff24";
      muted = "#9b9ba2";
      popover = "#2c2c3b";
      raised = "#323241";
      ring = "#b0b0b5";
      selected = "#ffffff17";
      solid = "#eeeeef";
      solid_foreground = "#161621";
      surface = "#1e1e2e";
      unknown = "#6d6d77";
      working = "#f9e2af";
    };

    stylix.targets.herdr-desktop.terminalColors =
      lib.mkIf (lib.length (lib.attrNames ghosttyPalette) >= 16)
        {
          background = lastOf ghosttyTheme.background;
          foreground = lastOf ghosttyTheme.foreground;
          selection = lib.mapNullable lastOf (ghosttyTheme.selection-background or null);
          cursor = lib.mapNullable lastOf (ghosttyTheme.cursor-color or null);
          ansi = lib.genList (i: ghosttyPalette.${toString i}) 16;
        };

    programs = {
      antigravity-cli.enable = lib.mkDefault true;
      claude-code.enable = lib.mkDefault true;
    };

    home = {
      packages = [
        # keep-sorted start
        herdrPkg
        pkgs.herdr-core
        # keep-sorted end
      ];

      activation.herdrChatSetup = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        run ${lib.getExe herdrPkg.chatSetup}
      '';
    };

    xdg.configFile = {
      "herdr-app/mods/chat".source = herdrPkg.chatMod;
      "herdr-app/mods/new-chat".source = herdrPkg.newChatMod;
    }
    // lib.mapAttrs' (
      provider: tplFile:
      lib.nameValuePair "herdr-core/templates/${provider}-chat.md" {
        source = tplFile;
      }
    ) herdrPkg.subagentTemplates;
  };
}
