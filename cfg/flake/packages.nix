{
  config,
  inputs,
  lib,
  ...
}:
let
  wlib = inputs.nix-wrapper-modules.lib;
in
{
  config = {
    packagesByName = {
      enable = true;
      path = ../../pkgs;
      overlays = [
        (import inputs.nix-lib { inherit lib; }).overlays.pkgs
        inputs.vicinae.overlays.default
      ];
      transform = name: pkg: {
        name = lib.replaceStrings [ "_" ] [ "-" ] name;
        package =
          if lib.isFunction pkg then
            pkg
          else
            pkg.overrideAttrs (old: {
              meta = {
                inherit (config.flake.meta) homepage maintainers;
                license = lib.licenses.agpl3Plus;
              }
              // (old.meta or { });
            });
      };
    };

    flake.overlays.distros = final: prev: {
      antigravity-cli = wlib.evalPackage [
        ../../distros/antigravity_cli
        {
          pkgs = prev;
          keepAwakePackage = lib.mkDefault (
            final.keep-awake or (prev.callPackage ../../pkgs/keep_awake/package.nix { })
          );
        }
      ];
      claude-code = wlib.evalPackage [
        ../../distros/claude_code
        {
          pkgs = prev;
          keepAwakePackage = lib.mkDefault (
            final.keep-awake or (prev.callPackage ../../pkgs/keep_awake/package.nix { })
          );
        }
      ];
      ghostty = wlib.evalPackage [
        ../../distros/ghostty
        {
          pkgs = prev;
        }
      ];
      herdr-desktop = wlib.evalPackage [
        ../../distros/herdr
        {
          pkgs = prev;
          chat.agents = {
            agy = lib.mkDefault final.antigravity-cli;
            claude = lib.mkDefault final.claude-code;
          };
        }
      ];
      neovim = wlib.evalPackage [
        ../../distros/neovim
        {
          pkgs = prev;
        }
      ];
      opencode = wlib.evalPackage [
        ../../distros/opencode
        {
          pkgs = prev;
          keepAwakePackage = lib.mkDefault (
            final.keep-awake or (prev.callPackage ../../pkgs/keep_awake/package.nix { })
          );
        }
      ];
      zellij = wlib.evalPackage [
        ../../distros/zellij
        {
          pkgs = prev;
        }
      ];
    };

    perSystem =
      { lib, pkgs, ... }:
      {
        config = {
          packages =
            let
              pkgs' = pkgs.extend (
                lib.composeExtensions config.flake.overlays.default config.flake.overlays.distros
              );
            in
            {
              # keep-sorted start block=yes
              agent-harness = pkgs'.opencode;
              inherit (pkgs') antigravity-cli;
              inherit (pkgs') claude-code;
              editor = pkgs'.neovim;
              herdr = pkgs'.herdr-desktop;
              multiplexer = pkgs'.zellij;
              terminal = pkgs'.ghostty;
              # keep-sorted end
            };

          packageBuildChecks.enable = true;
          packagePassthruTestsChecks.enable = true;
          packageMetadataChecks = {
            enable = true;
            checks = [
              (
                meta:
                if meta ? description then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "A description must be set";
                  }
              )
              (
                meta:
                if lib.hasPrefix meta.name (meta.description or "") then
                  {
                    success = false;
                    error = "The description should not repeat the package name";
                  }
                else
                  {
                    success = true;
                    error = null;
                  }
              )
              (
                meta:
                if
                  lib.substring 0 1 (meta.description or "")
                  == lib.toUpper (lib.substring 0 1 (meta.description or ""))
                then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The first word of the description should be capitalized";
                  }
              )
              (
                meta:
                if lib.hasInfix "\n" (meta.description or "") then
                  {
                    success = false;
                    error = "The description should not contain newlines";
                  }
                else
                  {
                    success = true;
                    error = null;
                  }
              )
              (
                meta:
                if lib.hasSuffix "." (meta.description or "") then
                  {
                    success = false;
                    error = "The description should not end with punctuation";
                  }
                else
                  {
                    success = true;
                    error = null;
                  }
              )
              (
                meta:
                if meta ? homepage then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "A homepage must be set";
                  }
              )
              (
                meta:
                if meta ? license then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "A license must be set";
                  }
              )
              (
                meta:
                if meta ? maintainers then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The maintainers must be set";
                  }
              )
              (
                meta:
                if lib.isList (meta.maintainers or [ ]) then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The maintainers must be a list";
                  }
              )
              (
                meta:
                if (lib.length (meta.maintainers or [ ])) > 0 then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "At least one maintainer must be set";
                  }
              )
              (
                meta:
                if meta ? platforms then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The supported platforms must be set";
                  }
              )
              (
                meta:
                if lib.isList (meta.platforms or [ ]) then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The supported platforms must be a list";
                  }
              )
              (
                meta:
                if meta ? sourceProvenance then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The source provenance must be set";
                  }
              )
              (
                meta:
                if lib.isList (meta.sourceProvenance or [ ]) then
                  {
                    success = true;
                    error = null;
                  }
                else
                  {
                    success = false;
                    error = "The source provenance must be a list";
                  }
              )
            ];
          };
        };
      };
  };
}
