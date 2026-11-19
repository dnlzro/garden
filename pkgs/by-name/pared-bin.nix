{
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pared-bin";
  version = "2.2.0";

  src = fetchurl {
    url = "https://github.com/4evy/pared/releases/download/${finalAttrs.version}/pared-macos-arm64.tar.gz";
    hash = "sha256-FNa7o2zwD6zJtzY0j+aja2D1tloyCz7s5m5By40WE/k=";
  };

  sourceRoot = ".";

  # The resource bundle must sit next to the executable for Bundle.module to
  # find it
  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin
    cp -a pared pared_Pared.bundle $out/bin/
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = {
    description = "Apple Intelligence controls and model cleanup for macOS";
    homepage = "https://github.com/4evy/pared";
    changelog = "https://github.com/4evy/pared/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "pared";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
  };
})
