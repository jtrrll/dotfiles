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

    # Catppuccin Latte, the light counterpart of the Mocha scheme in theme.nix.
    stylix.targets.herdr-desktop.lightPalette = {
      base00 = "#eff1f5";
      base01 = "#e6e9ef";
      base02 = "#ccd0da";
      base03 = "#bcc0cc";
      base04 = "#acb0be";
      base05 = "#4c4f69";
      base06 = "#dc8a78";
      base07 = "#7287fd";
      base08 = "#d20f39";
      base09 = "#fe640b";
      base0A = "#df8e1d";
      base0B = "#40a02b";
      base0C = "#179299";
      base0D = "#1e66f5";
      base0E = "#8839ef";
      base0F = "#dd7878";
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
