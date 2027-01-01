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
      "herdr-app/mods/new-chat".source =
        "${herdrPkg.herdr-chat}/share/herdr-chat/herdr-app/mods/new-chat";
    }
    // lib.mapAttrs' (
      provider: tplFile:
      lib.nameValuePair "herdr-core/templates/${provider}-chat.md" {
        source = tplFile;
      }
    ) herdrPkg.subagentTemplates;
  };
}
