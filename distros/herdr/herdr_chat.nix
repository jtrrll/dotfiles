{
  fetchzip,
  lib,
  nix-update-script,
  nodejs,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "herdr-chat";
  version = "0.8.0";

  src = fetchzip {
    url = "https://github.com/ChmaraX/herdr-chat/releases/download/v${finalAttrs.version}/herdr-chat-${finalAttrs.version}.tar.gz";
    hash = "sha256-Aw3DbgpCbnkvopbs1Cv6be5D8iwMk+ts+ebS1vzZsaw=";
  };

  dontBuild = true;

  installPhase = ''
    runHook preInstall

    share="$out/share/herdr-chat"
    mkdir -p "$share" "$out/bin"

    cp -R package.json host herdr-app install extension bin "$share/"
    ${lib.getExe nodejs} "$share/host/main.js" build > "$share/build.json"

    cat > "$out/bin/herdr-chat-host" <<EOF
    #!/bin/sh
    exec "\''${HERDR_CHAT_NODE:-${lib.getExe nodejs}}" "$share/host/main.js" "\$@"
    EOF
    chmod +x "$out/bin/herdr-chat-host"

    cat > "$out/bin/herdr-chat-subagent" <<EOF
    #!/bin/sh
    exec "\''${HERDR_CHAT_NODE:-${lib.getExe nodejs}}" "$share/host/main.js" run "\$@"
    EOF
    chmod +x "$out/bin/herdr-chat-subagent"

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Native GUI chat mod for coding agents in Herdr Desktop";
    homepage = "https://github.com/ChmaraX/herdr-chat";
    license = lib.licenses.mit;
    mainProgram = "herdr-chat-host";
    platforms = lib.platforms.unix;
    sourceProvenance = [ lib.sourceTypes.fromSource ];
  };
})
