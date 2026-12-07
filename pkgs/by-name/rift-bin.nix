{
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "rift-bin";
  version = "0.8.10";

  src = fetchurl {
    url = "https://github.com/acsandmann/rift/releases/download/v${finalAttrs.version}/rift-universal-macos-${finalAttrs.version}.tar.gz";
    hash = "sha256-qnhiU1Dja8SVC16lIYTJzMgM5NoDrPmeJNZPzsSIu3c=";
  };

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 rift rift-cli -t $out/bin
    install -Dm644 rift.default.toml -t $out/share/rift
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = {
    description = "Tiling window manager for macOS";
    homepage = "https://github.com/acsandmann/rift";
    changelog = "https://github.com/acsandmann/rift/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    mainProgram = "rift";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
