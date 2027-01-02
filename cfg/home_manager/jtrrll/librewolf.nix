{
  config,
  lib,
  options,
  pkgs,
  ...
}:
let
  mkExtension = slug: {
    installation_mode = "force_installed";
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
  };
in
{
  config = lib.mkMerge [
    { programs.librewolf.enable = lib.mkDefault true; }
    (lib.mkIf config.programs.librewolf.enable {
      programs.librewolf.policies.ExtensionSettings = {
        "webextension@metamask.io" = mkExtension "ether-metamask";
        "sponsorBlocker@ajay.app" = mkExtension "sponsorblock";
      };
    })
    (lib.mkIf config.programs.librewolf.enable {
      programs.librewolf = {
        # Current LibreWolf keeps its profile under XDG, while Home Manager defaults to the legacy
        # ~/.librewolf. Point at the profile that already exists instead of creating a new one.
        configPath = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
          lib.removePrefix "${config.home.homeDirectory}/" "${config.xdg.configHome}/librewolf/librewolf"
        );
        profiles.default = {
          isDefault = true;
          path = "q2p2poij.default";
          # The Stylix theme is written as extension settings, which Home Manager won't overwrite silently.
          extensions.force = true;
        };
      };
    })
    # Stylix only styles the profiles it is told about.
    (lib.mkIf (options ? stylix && config.programs.librewolf.enable) {
      stylix.targets.librewolf = {
        profileNames = [ "default" ];
        colorTheme.enable = true;
      };
    })
  ];
}
