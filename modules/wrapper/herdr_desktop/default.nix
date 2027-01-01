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

  providerMeta = {
    agy = {
      label = "Antigravity";
      icon = "mods/chat/icons/providers/agy.svg";
      tint = false;
      words = "agy antigravity";
    };
    claude = {
      label = "Claude Code";
      icon = "mods/chat/icons/providers/claude.svg";
      tint = false;
      words = "claude claude-code";
    };
    codex = {
      label = "Codex";
      icon = "mods/chat/icons/providers/codex.svg";
      tint = false;
      words = "codex openai";
    };
    devin = {
      label = "Devin";
      icon = "mods/chat/icons/providers/devin.svg";
      tint = true;
      words = "devin";
    };
    omp = {
      label = "omp";
      icon = "mods/chat/icons/providers/omp.svg";
      tint = true;
      words = "omp oh-my-pi";
    };
    pi = {
      label = "Pi";
      icon = "mods/chat/icons/providers/pi.svg";
      tint = true;
      words = "pi";
    };
  };

  metaForProvider =
    provider:
    providerMeta.${provider} or {
      label = provider;
      icon = "mods/chat/icons/bot.svg";
      tint = true;
      words = provider;
    };

  configuredAgentsList = lib.mapAttrsToList (
    id: _:
    let
      meta = metaForProvider id;
    in
    {
      inherit id;
      inherit (meta)
        label
        icon
        tint
        words
        ;
    }
  ) config.chat.agents;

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

  paletteEntries = [
    {
      title = "New chat";
      command = "mod.open";
      args = {
        name = "new-chat";
      };
      group = "Chat";
      words = "chat agent launcher herdr-chat tab";
    }
    {
      title = "Split right with chat";
      command = "new-chat.split-right";
      group = "Chat";
      words = "chat agent pane split right vertical launcher";
    }
    {
      title = "Split down with chat";
      command = "new-chat.split-down";
      group = "Chat";
      words = "chat agent pane split down horizontal launcher";
    }
  ]
  ++ lib.concatMap (agent: [
    {
      title = "New ${agent.label} chat";
      command = "new-chat.${agent.id}";
      group = "Chat";
      words = "chat agent tab ${agent.words}";
    }
    {
      title = "Split right with ${agent.label} chat";
      command = "new-chat.split-right-${agent.id}";
      group = "Chat";
      words = "chat agent pane split right vertical ${agent.words}";
    }
    {
      title = "Split down with ${agent.label} chat";
      command = "new-chat.split-down-${agent.id}";
      group = "Chat";
      words = "chat agent pane split down horizontal ${agent.words}";
    }
  ]) configuredAgentsList
  ++ [
    {
      title = "Continue as chat";
      command = "new-chat.continue";
      group = "Chat";
      words = "chat agent tui handoff continue";
    }
  ];

  paletteJson = pkgs.writeText "herdr-new-chat-palette.json" (builtins.toJSON paletteEntries);

  newChatMod =
    pkgs.runCommand "herdr-new-chat-mod"
      {
        nativeBuildInputs = [ pkgs.nodejs ];
      }
      ''
        mkdir -p "$out"
        cp -R ${herdrChatShare}/herdr-app/mods/new-chat/. "$out/"
        chmod -R u+w "$out"
        node ${./patch_new_chat.mjs} "$out" ${paletteJson}
      '';

  chatNewMenuAgentsJs = pkgs.writeText "herdr-chat-new-menu-agents.js" ''
    export const CHAT_AGENTS = ${
      builtins.toJSON (
        map (agent: {
          inherit (agent)
            id
            label
            icon
            tint
            ;
        }) configuredAgentsList
      )
    };
  '';

  chatNewMenuMod = pkgs.runCommand "herdr-chat-new-menu-mod" { } ''
    mkdir -p "$out"
    cp ${./chat_new_menu.js} "$out/main.js"
    cp ${chatNewMenuAgentsJs} "$out/agents.js"
    printf '%s\n' '{ "place": "none" }' > "$out/mod.json"
  '';

  mkSubagentTemplate =
    provider:
    let
      displayName = (metaForProvider provider).label;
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

  chatStamp = "${config.package}:${config.herdrChatPackage}:${chatMod}:${newChatMod}:${chatNewMenuMod}:${./patch_tabs.mjs}";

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
      new_chat_mod=${lib.escapeShellArg newChatMod}
      chat_new_menu_mod=${lib.escapeShellArg chatNewMenuMod}
      patch_tabs=${lib.escapeShellArg ./patch_tabs.mjs}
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
      install_mod_if_unmanaged new-chat "$new_chat_mod"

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
      tab_bases="$(node "$patch_tabs" stage "$app_home/mods" "$stage" "$chat_new_menu_mod")"
      chmod -R u+w "$stage"

      all_bases="$(jq -n --argjson a "$bases" --argjson b "$tab_bases" '$a + $b')"
      all_ext_mods=(chat-agents chat-side chat-menu chat-new-menu chat-sheet-tabs chat-tabs)

      installed_mods=()
      for mod in "''${all_ext_mods[@]}"; do
        why="$(jq -rn --argjson b "$all_bases" --arg m "$mod" '$b[$m] // ""')"
        if [ "$why" != "ok" ] && [ -n "$why" ]; then
          rm -rf "''${stage:?}/$mod"
          continue
        fi
        if [ ! -d "$stage/$mod" ]; then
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
      layout_ok=0
      if layout_out="$(node "$share/install/layout.js" install "$app_home" --app "$app_bin" "''${layout_args[@]}" 2>&1)"; then
        layout_ok=1
        case "$layout_out" in
          *"new-chat's keys"*) direct=1 ;;
        esac

        tab_layout_args=()
        if has_mod chat-new-menu; then
          has_mod chat-sheet-tabs && tab_layout_args+=(--sheet-tabs)
          has_mod chat-tabs && tab_layout_args+=(--tabs)
        fi
        if [ "''${#tab_layout_args[@]}" -gt 0 ]; then
          node "$patch_tabs" layout "$app_home" --app "$app_bin" "''${tab_layout_args[@]}" >/dev/null
        fi
      else
        echo "herdr-chat: layout not patched yet (launch Herdr Desktop and re-run setup to patch layout)" >&2
      fi

      if [ -f "$app_home/keys.json" ]; then
        key_args=()
        [ "$direct" -eq 1 ] || key_args+=(--no-direct)
        node "$share/install/keys.js" install "$app_home" "''${key_args[@]}" >/dev/null
      fi

      if [ "$layout_ok" -eq 1 ]; then
        printf '%s\n' "$stamp_value" > "$stamp_file"
      fi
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
            if [ ! -f "$_herdr_stamp_file" ] || [ "$(cat "$_herdr_stamp_file" 2>/dev/null)" != "$_herdr_expected_stamp" ]; then
              (
                _herdr_app_bin=${lib.escapeShellArg (lib.getExe config.package)}
                _herdr_i=0
                while [ "$_herdr_i" -lt 30 ]; do
                  if [ -f "$_herdr_app_home/installed.json" ] && "$_herdr_app_bin" status >/dev/null 2>&1; then
                    ${lib.getExe chatSetup} || true
                    break
                  fi
                  sleep 0.5
                  _herdr_i=$((_herdr_i + 1))
                done
              ) >/dev/null 2>&1 &
            fi
          fi
        fi
      ''
    ];

    passthru = {
      herdr-core = config.herdrCorePackage;
    }
    // lib.optionalAttrs config.chat.enable {
      inherit
        chatMod
        chatNewMenuMod
        chatSetup
        newChatMod
        subagentTemplates
        ;
      herdr-chat = config.herdrChatPackage;
    }
    // {
      tests.wrapper = pkgs.runCommand "${config.binName}-wrapper-test" { } ''
        export HOME="$TMPDIR"
        herdr=${lib.escapeShellArg "${config.wrapper}/bin/${config.binName}"}
        jq=${lib.escapeShellArg (lib.getExe pkgs.jq)}
        node=${lib.escapeShellArg (lib.getExe pkgs.nodejs)}

        "$herdr" --version
        ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
          ${lib.escapeShellArg "${config.wrapper}/Applications/Herdr.app/Contents/MacOS/Herdr"} --version
        ''}
        ${lib.optionalString config.chat.enable ''
          "$herdr" check ${lib.escapeShellArg chatMod}
          "$herdr" check ${lib.escapeShellArg newChatMod}
          "$jq" -e '.channel == "nix" and (.host | length > 0) and (.build | length > 0)' ${lib.escapeShellArg "${chatMod}/config.json"} >/dev/null
          "$jq" -e '
            (.palette | type == "array")
            and any(.palette[]; .command == "mod.open" and .args.name == "new-chat")
            and any(.palette[]; .command == "new-chat.split-right")
            and any(.palette[]; .command == "new-chat.split-down")
            and any(.palette[]; .command == "new-chat.continue")
          ' ${lib.escapeShellArg "${newChatMod}/mod.json"} >/dev/null
          ${lib.concatStringsSep "\n" (
            lib.mapAttrsToList (provider: _: ''
              "$jq" -e --arg p ${lib.escapeShellArg provider} '.[$p] | type == "string" and length > 0' ${lib.escapeShellArg "${chatMod}/config.json"} >/dev/null
              "$jq" -e --arg p ${lib.escapeShellArg provider} '
                any(.palette[]; .command == ("new-chat." + $p))
                and any(.palette[]; .command == ("new-chat.split-right-" + $p))
                and any(.palette[]; .command == ("new-chat.split-down-" + $p))
              ' ${lib.escapeShellArg "${newChatMod}/mod.json"} >/dev/null
            '') config.chat.agents
          )}

          fixture="$TMPDIR/herdr-fixture"
          mkdir -p "$fixture/mods/new-menu" "$fixture/mods/sheet-tabs" "$fixture/mods/tabs" "$fixture/layouts" "$fixture/stage"
          cat > "$fixture/mods/new-menu/main.js" <<'EOF'
          import { View, div } from "gpui-kit";
          export default class NewMenu extends View {
            row(id, _icon, name) { return div().id(id).child(name); }
            render() { return div().id("new-menu"); }
          }
          EOF
          cat > "$fixture/mods/sheet-tabs/main.js" <<'EOF'
          import { View, div } from "gpui-kit";
          import { openOverlay } from "herdr";
          export default class Tabs extends View {
            render() {
              return div().id("tab-new").on_click(() => openOverlay({ mod: "new-menu", kind: "popup", width: 250, height: 512 }));
            }
          }
          EOF
          printf '%s\n' '{ "place": "none", "title": "Sheet tabs" }' > "$fixture/mods/sheet-tabs/mod.json"
          cp "$fixture/mods/sheet-tabs/main.js" "$fixture/mods/tabs/main.js"
          printf '%s\n' '{ "place": "none", "title": "Tabs" }' > "$fixture/mods/tabs/mod.json"

          stage_out="$("$node" ${lib.escapeShellArg ./patch_tabs.mjs} stage "$fixture/mods" "$fixture/stage" ${lib.escapeShellArg chatNewMenuMod})"
          "$jq" -en --argjson s "$stage_out" '$s["chat-new-menu"] == "ok" and $s["chat-sheet-tabs"] == "ok" and $s["chat-tabs"] == "ok"' >/dev/null
          "$herdr" check "$fixture/stage/chat-new-menu"
          "$herdr" check "$fixture/stage/chat-sheet-tabs"
          "$herdr" check "$fixture/stage/chat-tabs"
          grep -Fq 'mod: "chat-new-menu"' "$fixture/stage/chat-sheet-tabs/main.js"
          expected_height=${
            toString (
              let
                n = builtins.length configuredAgentsList;
                extra = if n == 0 then 44 else 36 + n * 31;
              in
              lib.min 760 (512 + extra)
            )
          }
          grep -Fq "height: $expected_height" "$fixture/stage/chat-sheet-tabs/main.js"

          printf '%s\n' '{ "layout:main": { "json": "x" } }' > "$fixture/installed.json"
          printf '%s\n' '{ "layout": "main-copy" }' > "$fixture/shared.json"
          cat > "$fixture/layouts/main-copy.json" <<'EOF'
          {
            "id": "root",
            "type": "column",
            "cloned_from": { "name": "main", "version": "1" },
            "children": [
              { "id": "tabs", "type": "block", "content": { "mod": "sheet-tabs" } },
              { "id": "custom", "type": "block", "content": { "mod": "third-party-tabs" } }
            ]
          }
          EOF

          layout_out="$("$node" ${lib.escapeShellArg ./patch_tabs.mjs} layout "$fixture" --sheet-tabs --tabs)"
          "$jq" -en --argjson r "$layout_out" '$r.status == "changed" and $r.layout == "main-copy"' >/dev/null
          "$jq" -e '
            .children[0].content.mod == "chat-sheet-tabs"
            and .children[0].content.props.replaces.mod == "sheet-tabs"
            and .children[1].content.mod == "third-party-tabs"
          ' "$fixture/layouts/main-copy.json" >/dev/null

          layout_again="$("$node" ${lib.escapeShellArg ./patch_tabs.mjs} layout "$fixture" --sheet-tabs --tabs)"
          "$jq" -en --argjson r "$layout_again" '$r.status == "already"' >/dev/null

          ${lib.escapeShellArg "${config.herdrChatPackage}/bin/herdr-chat-host"} build | "$jq" -e '.build | length > 0' >/dev/null
        ''}
        touch "$out"
      '';
    };
  };
}
