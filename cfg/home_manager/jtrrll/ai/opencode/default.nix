{
  config,
  lib,
  options,
  ...
}:
{
  config = lib.mkMerge [
    { programs.opencode.enable = lib.mkDefault true; }
    (lib.mkIf config.programs.opencode.enable {
      home.sessionVariables = {
        AGENT_HARNESS = config.programs.opencode.package.meta.mainProgram;
        OPENCODE_DISABLE_FREE_MODELS = "1";
      };
      programs = {
        git.ignores = [
          ".opencode"
        ];
        opencode = {
          enableMcpIntegration = true;
          agents =
            let
              agentsDir = ./agents;
              agentFiles = lib.pipe (builtins.readDir agentsDir) [
                (lib.filterAttrs (_: type: type == "regular"))
                (lib.filterAttrs (name: _: lib.hasSuffix ".md" name))
                builtins.attrNames
              ];
            in
            lib.listToAttrs (
              map (
                name:
                let
                  baseName = lib.removeSuffix ".md" name;
                  hyphenated = builtins.replaceStrings [ "_" ] [ "-" ] baseName;
                in
                lib.nameValuePair hyphenated (agentsDir + "/${name}")
              ) agentFiles
            );
          context =
            let
              rulesDir = ./rules;
              ruleFiles = lib.pipe (builtins.readDir rulesDir) [
                (lib.filterAttrs (_: type: type == "regular"))
                (lib.filterAttrs (name: _: lib.hasSuffix ".md" name))
                (attrs: lib.sort (a: b: a < b) (builtins.attrNames attrs))
                (map (name: builtins.readFile (rulesDir + "/${name}")))
              ];
            in
            "# Rules\n\n" + lib.concatStringsSep "\n" ruleFiles;
          cli.theme.name = "system";
          settings.plugins = [
            # Runs the installed `agy acp` as the "Gemini Agent" provider. Sign-in stays in `agy`.
            "opencode-gemini-agent@1.2.1"
          ];
        };
      };
    })
    (lib.mkIf (options ? stylix) { stylix.targets.opencode.colors.enable = false; })
  ];
}
