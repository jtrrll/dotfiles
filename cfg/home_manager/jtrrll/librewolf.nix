{
  config,
  lib,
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
      programs.librewolf = {
        # Keep using the profile LibreWolf already created rather than a fresh one. Current
        # LibreWolf keeps it under XDG, while Home Manager defaults to the legacy ~/.librewolf.
        configPath = lib.mkIf pkgs.stdenv.hostPlatform.isLinux ".config/librewolf/librewolf";
        profiles.default.path = "q2p2poij.default";
      };
      programs.librewolf.policies.ExtensionSettings = {
        "webextension@metamask.io" = mkExtension "ether-metamask";
        "sponsorBlocker@ajay.app" = mkExtension "sponsorblock";
      };
    })
  ];
}
