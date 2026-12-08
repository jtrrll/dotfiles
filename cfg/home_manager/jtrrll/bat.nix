{
  config,
  lib,
  options,
  pkgs,
  ...
}:
{
  config = lib.mkMerge [
    { programs.bat.enable = lib.mkDefault true; }
    (lib.mkIf config.programs.bat.enable {
      programs.bat = {
        config.theme = "Visual Studio Dark+";
        themes."Visual Studio Dark+" = {
          src = pkgs.fetchFromGitHub {
            owner = "vidann1";
            repo = "visual-studio-dark-plus";
            rev = "01ee1e8e0dc578f3b4e8c0dbb6aa0279b4a26a40";
            sha256 = "1psxdmm58sjkcg72gnqym4dwhf4ci9hxfb5k1vx7hsjiz6lm1pg6";
            meta.license = lib.licenses.unfree;
          };
          file = "Visual Studio Dark+.tmTheme";
        };
        extraPackages = with pkgs.bat-extras; [
          batdiff
          batgrep
          batman
        ];
      };
    })
    (lib.mkIf (options ? stylix) { stylix.targets.bat.colors.enable = false; })
  ];
}
