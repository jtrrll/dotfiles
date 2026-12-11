{
  lib,
  pkgs,
  wlib,
  ...
}:
{
  imports = [ wlib.wrapperModules.ghostty ];

  config = {
    drv.meta.sourceProvenance = lib.mkDefault [
      (
        if pkgs.stdenv.hostPlatform.isDarwin then
          lib.sourceTypes.binaryNativeCode
        else
          lib.sourceTypes.fromSource
      )
    ];

    settings = {
      auto-update = lib.mkDefault "off";
      font-thicken = lib.mkDefault true;
      macos-option-as-alt = lib.mkDefault true;
      window-padding-x = lib.mkDefault 8;
      window-padding-y = lib.mkDefault 8;
    };

    constructFiles.ghosttyConfig.content = lib.mkAfter (
      lib.concatStringsSep "\n" (
        [
          "config-file = ?~/.config/ghostty/config"
          "config-file = ?~/.config/ghostty/config.ghostty"
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          "config-file = ?~/Library/Application Support/com.mitchellh.ghostty/config"
          "config-file = ?~/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
        ]
      )
    );
  };
}
