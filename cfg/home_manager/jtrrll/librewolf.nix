{
  config,
  lib,
  options,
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
    (lib.mkIf (options ? stylix) { stylix.targets.librewolf.enable = false; })
  ];
}
