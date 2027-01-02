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
