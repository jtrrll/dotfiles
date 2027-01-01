{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
let
  defaultHerdrChat = pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "herdr-chat";
    version = "0.8.0";

    src = pkgs.fetchzip {
      url = "https://github.com/ChmaraX/herdr-chat/releases/download/v${finalAttrs.version}/herdr-chat-${finalAttrs.version}.tar.gz";
      hash = "sha256-Aw3DbgpCbnkvopbs1Cv6be5D8iwMk+ts+ebS1vzZsaw=";
    };

    dontBuild = true;

    installPhase = ''
      runHook preInstall

      share="$out/share/herdr-chat"
      mkdir -p "$share" "$out/bin"

      cp -R package.json host herdr-app install extension bin "$share/"
      ${lib.getExe pkgs.nodejs} "$share/host/main.js" build > "$share/build.json"

      cat > "$out/bin/herdr-chat-host" <<EOF
      #!/bin/sh
      exec "\''${HERDR_CHAT_NODE:-${lib.getExe pkgs.nodejs}}" "$share/host/main.js" "\$@"
      EOF
      chmod +x "$out/bin/herdr-chat-host"

      cat > "$out/bin/herdr-chat-subagent" <<EOF
      #!/bin/sh
      exec "\''${HERDR_CHAT_NODE:-${lib.getExe pkgs.nodejs}}" "$share/host/main.js" run "\$@"
      EOF
      chmod +x "$out/bin/herdr-chat-subagent"

      runHook postInstall
    '';

    meta = {
      description = "Native GUI chat mod for coding agents in Herdr Desktop";
      homepage = "https://github.com/ChmaraX/herdr-chat";
      license = lib.licenses.mit;
      mainProgram = "herdr-chat-host";
      platforms = lib.platforms.unix;
      sourceProvenance = [ lib.sourceTypes.fromSource ];
    };
  });

  providerDisplayNames = {
    agy = "Antigravity";
    claude = "Claude Code";
    codex = "Codex";
    devin = "Devin";
    omp = "omp";
    pi = "Pi";
  };

  herdrChatShare = "${config.herdrChatPackage}/share/herdr-chat";

  chatModBaseConfig = {
    host = "${config.herdrChatPackage}/bin/herdr-chat-host";
    node = lib.getExe pkgs.nodejs;
    hc = lib.getExe' config.herdrCorePackage "hc";
    inherit (config.herdrChatPackage) version;
    channel = "nix";
  }
  // lib.mapAttrs (_: pkg: lib.getExe pkg) config.chat.agents;

  chatMod =
    pkgs.runCommand "herdr-chat-mod"
      {
        nativeBuildInputs = [ pkgs.jq ];
      }
      ''
        mkdir -p "$out"
        cp -R ${herdrChatShare}/herdr-app/mods/chat/. "$out/"
        chmod -R u+w "$out"
        jq -n \
          --argjson base ${lib.escapeShellArg (builtins.toJSON chatModBaseConfig)} \
          --slurpfile build ${herdrChatShare}/build.json \
          '$base + { build: $build[0].build, installedAt: 0 }' \
          > "$out/config.json"
      '';

  mkSubagentTemplate =
    provider:
    let
      displayName = providerDisplayNames.${provider} or provider;
    in
    pkgs.writeText "${provider}-chat.md" ''
      ---
      description: ${displayName} as a sub-agent the person can open as a chat in Herdr (its row in the agents list). Give it the task in hc run.
      command: '${config.herdrChatPackage}/bin/herdr-chat-subagent' --provider ${provider}
      installed-by: herdr-chat
      ---
      You are a sub-agent: another agent started you with hc run and gave you the task below. Stay within it. The person may also write to you here.
    '';

  subagentTemplates = lib.mapAttrs (provider: _: mkSubagentTemplate provider) config.chat.agents;

  chatStamp = "${config.package}:${config.herdrChatPackage}:${chatMod}";

  chatSetup = pkgs.writeShellApplication {
    name = "herdr-chat-setup";
    runtimeInputs = [
      config.herdrCorePackage
      pkgs.coreutils
      pkgs.jq
      pkgs.nodejs
    ];
    text = ''
      app_home="''${HERDR_APP_HOME:-''${XDG_CONFIG_HOME:-$HOME/.config}/herdr-app}"
      tpl_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/herdr-core/templates"
      share=${lib.escapeShellArg herdrChatShare}
      chat_mod=${lib.escapeShellArg chatMod}
      app_bin=${lib.escapeShellArg (lib.getExe config.package)}
      stamp_value=${lib.escapeShellArg chatStamp}
      stamp_file="$app_home/data/herdr-chat/.nix-distro-stamp"
      mark=".herdr-chat"

      install_mod_if_unmanaged() {
        local mod_name="$1"
        local src_dir="$2"
        local target="$app_home/mods/$mod_name"

        if [ -L "$target" ]; then
          return 0
        fi
        if [ -e "$target" ] && [ ! -f "$target/$mark" ]; then
          echo "herdr-chat: skipping mods/$mod_name (exists and not managed by herdr-chat)" >&2
          return 0
        fi

        mkdir -p "$app_home/mods"
        local tmp_mod
        tmp_mod="$(mktemp -d "''${TMPDIR:-/tmp}/herdr-chat-$mod_name.XXXX")"
        cp -R "$src_dir/." "$tmp_mod/"
        chmod -R u+w "$tmp_mod"
        touch "$tmp_mod/$mark"
        rm -rf "$target"
        mv "$tmp_mod" "$target"
      }

      install_mod_if_unmanaged chat "$chat_mod"
      install_mod_if_unmanaged new-chat "$share/herdr-app/mods/new-chat"

      ${lib.concatStringsSep "\n" (
        lib.mapAttrsToList (provider: tplFile: ''
          tpl_target="$tpl_dir/${provider}-chat.md"
          if [ ! -L "$tpl_target" ]; then
            if [ ! -e "$tpl_target" ] || grep -qx "installed-by: herdr-chat" "$tpl_target"; then
              mkdir -p "$tpl_dir"
              cp -f ${lib.escapeShellArg tplFile} "$tpl_target"
              chmod u+w "$tpl_target"
            fi
          fi
        '') subagentTemplates
      )}

      if [ ! -f "$app_home/installed.json" ]; then
        echo "herdr-chat: $app_home is not initialized yet; launch Herdr Desktop once to wire keys, layout, and sidebar/menu mods." >&2
        exit 0
      fi

      stage="$(mktemp -d "''${TMPDIR:-/tmp}/herdr-chat-stage.XXXX")"
      trap 'rm -rf "$stage"' EXIT

      ext_mods=(chat-agents chat-side chat-menu)
      for mod in "''${ext_mods[@]}"; do
        cp -R "$share/herdr-app/mods/$mod" "$stage/$mod"
        chmod -R u+w "$stage/$mod"
        touch "$stage/$mod/$mark"
      done

      bases="$(node "$share/install/mods.js" bases "$app_home/mods" "$stage")"
      installed_mods=()
      for mod in "''${ext_mods[@]}"; do
        why="$(jq -rn --argjson b "$bases" --arg m "$mod" '$b[$m] // ""')"
        if [ "$why" != "ok" ] && [ -n "$why" ]; then
          rm -rf "''${stage:?}/$mod"
          continue
        fi
        target="$app_home/mods/$mod"
        if [ -e "$target" ] && [ ! -f "$target/$mark" ]; then
          echo "herdr-chat: skipping mods/$mod (exists and not managed by herdr-chat)" >&2
          rm -rf "''${stage:?}/$mod"
          continue
        fi
        if ! "$app_bin" check "$stage/$mod" >/dev/null 2>&1; then
          echo "herdr-chat: skipping mods/$mod (failed herdr-app check)" >&2
          rm -rf "''${stage:?}/$mod"
          continue
        fi
        installed_mods+=("$mod")
      done

      mkdir -p "$app_home/mods" "$app_home/data/herdr-chat"
      for mod in "''${installed_mods[@]}"; do
        rm -rf "''${app_home:?}/mods/$mod"
        mv "$stage/$mod" "$app_home/mods/$mod"
      done

      has_mod() {
        local needle="$1"
        for m in "''${installed_mods[@]}"; do
          [ "$m" = "$needle" ] && return 0
        done
        return 1
      }

      layout_args=()
      has_mod chat-agents || layout_args+=(--no-agents)
      has_mod chat-side || layout_args+=(--no-side)
      has_mod chat-menu || layout_args+=(--no-menu)

      direct=0
      if layout_out="$(node "$share/install/layout.js" install "$app_home" --app "$app_bin" "''${layout_args[@]}" 2>&1)"; then
        case "$layout_out" in
          *"new-chat's keys"*) direct=1 ;;
        esac
      else
        echo "herdr-chat: layout not patched yet (launch Herdr Desktop and re-run setup to patch layout)" >&2
      fi

      if [ -f "$app_home/keys.json" ]; then
        key_args=()
        [ "$direct" -eq 1 ] || key_args+=(--no-direct)
        node "$share/install/keys.js" install "$app_home" "''${key_args[@]}" >/dev/null
      fi

      printf '%s\n' "$stamp_value" > "$stamp_file"
    '';
  };
in
{
  imports = [ wlib.modules.default ];

  options = {
    herdrCorePackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.herdr-core;
      defaultText = lib.literalExpression "pkgs.herdr-core";
      description = "Herdr Core (`hc`) package bundled in runtime PATH and referenced by `herdr-chat`.";
    };

    herdrChatPackage = lib.mkOption {
      type = lib.types.package;
      default = defaultHerdrChat;
      defaultText = lib.literalExpression "<derivation herdr-chat>";
      description = "Herdr Chat mod and host derivation bundled inside the Herdr distro.";
    };

    chat = {
      enable = lib.mkEnableOption "the herdr-chat native GUI chat mod";

      agents = lib.mkOption {
        type = lib.types.attrsOf lib.types.package;
        default = { };
        description = "Coding agent packages keyed by herdr-chat provider ID (`claude`, `agy`, `pi`, `codex`, `omp`, `devin`).";
      };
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
    ]
    ++ lib.optionals config.chat.enable (
      [
        config.herdrChatPackage
        pkgs.nodejs
      ]
      ++ lib.attrValues config.chat.agents
    );

    runShell = lib.mkIf config.chat.enable [
      ''
        _herdr_is_gui_launch=0
        if [ "$#" -eq 0 ]; then
          _herdr_is_gui_launch=1
        elif [ "$#" -eq 1 ]; then
          case "$1" in
            -psn_*) _herdr_is_gui_launch=1 ;;
          esac
        fi

        if [ "$_herdr_is_gui_launch" -eq 1 ]; then
          _herdr_app_home="''${HERDR_APP_HOME:-''${XDG_CONFIG_HOME:-$HOME/.config}/herdr-app}"
          _herdr_stamp_file="$_herdr_app_home/data/herdr-chat/.nix-distro-stamp"
          _herdr_expected_stamp=${lib.escapeShellArg chatStamp}
          if [ ! -f "$_herdr_stamp_file" ] || [ "$(cat "$_herdr_stamp_file" 2>/dev/null)" != "$_herdr_expected_stamp" ]; then
            ${lib.getExe chatSetup} || true
          fi
        fi
      ''
    ];

    passthru = {
      herdr-core = config.herdrCorePackage;
    }
    // lib.optionalAttrs config.chat.enable {
      inherit chatMod chatSetup subagentTemplates;
      herdr-chat = config.herdrChatPackage;
    }
    // {
      tests.wrapper = pkgs.runCommand "${config.binName}-wrapper-test" { } ''
        export HOME="$TMPDIR"
        herdr=${lib.escapeShellArg "${config.wrapper}/bin/${config.binName}"}
        "$herdr" --version
        ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
          ${lib.escapeShellArg "${config.wrapper}/Applications/Herdr.app/Contents/MacOS/Herdr"} --version
        ''}
        ${lib.optionalString config.chat.enable ''
          "$herdr" check ${lib.escapeShellArg chatMod}
          "$herdr" check ${lib.escapeShellArg "${herdrChatShare}/herdr-app/mods/new-chat"}
          ${lib.getExe pkgs.jq} -e '.channel == "nix" and (.host | length > 0) and (.build | length > 0)' ${lib.escapeShellArg "${chatMod}/config.json"} >/dev/null
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (
              provider: _:
              ''${lib.getExe pkgs.jq} -e --arg p ${lib.escapeShellArg provider} '.[$p] | type == "string" and length > 0' ${lib.escapeShellArg "${chatMod}/config.json"} >/dev/null''
            ) config.chat.agents
          )}
          ${lib.escapeShellArg "${config.herdrChatPackage}/bin/herdr-chat-host"} build | ${lib.getExe pkgs.jq} -e '.build | length > 0' >/dev/null
        ''}
        touch "$out"
      '';
    };
  };
}
