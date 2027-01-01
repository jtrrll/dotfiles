{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
{
  imports = [ wlib.modules.default ];

  options = {
    herdrCorePackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.herdr-core;
      defaultText = lib.literalExpression "pkgs.herdr-core";
      description = "Herdr Core (`hc`) package bundled in runtime PATH.";
    };
  };

  config = {
    package = lib.mkDefault pkgs.herdr-desktop;

    drv.meta.sourceProvenance = lib.mkDefault [ lib.sourceTypes.fromSource ];

    filesToPatch = [
      "share/applications/*.desktop"
    ];

    wrapperVariants.Herdr = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      wrapperImplementation = "binary";
      mirror = false;
      package = placeholder "out";
      exePath = lib.removePrefix "/" config.wrapperPaths.relPath;
      binName = "Herdr";
      binDir = "Applications/Herdr.app/Contents/MacOS";
    };

    runtimePkgs = [
      config.herdrCorePackage
    ];

    passthru = {
      herdr-core = config.herdrCorePackage;
      tests.wrapper = pkgs.runCommand "${config.binName}-wrapper-test" { } ''
        export HOME="$TMPDIR"
        herdr=${lib.escapeShellArg "${config.wrapper}/bin/${config.binName}"}

        "$herdr" --version
        ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
          ${lib.escapeShellArg "${config.wrapper}/Applications/Herdr.app/Contents/MacOS/Herdr"} --version
        ''}
        touch "$out"
      '';
    };
  };
}
