{
  config,
  lib,
  ...
}:
let
  cfg = config.stylix.targets.librewolf;
in
{
  # Stylix only styles the profiles it is told about, and it can't discover them
  # itself without infinite recursion, so style a single profile and make sure it exists.
  config = lib.mkIf (config.stylix.enable && config.programs.librewolf.enable && cfg.enable) {
    stylix.targets.librewolf = {
      profileNames = lib.mkDefault [ "default" ];
      colorTheme.enable = lib.mkDefault true;
    };
    programs.librewolf.profiles.default = {
      isDefault = lib.mkDefault true;
      # The Firefox Color theme is written as extension settings, which HM refuses to overwrite silently.
      extensions.force = lib.mkDefault true;
    };
  };
}
