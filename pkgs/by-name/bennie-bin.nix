{
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "bennie-bin";
  version = "0.1.1";

  src = fetchurl {
    url = "https://github.com/dnlzro/bennie/releases/download/v${finalAttrs.version}/bennie-v${finalAttrs.version}-arm64.tar.gz";
    hash = "sha256-qGackgG8knyZ9GQxUCHO1x9mg3oJVpYg0AUgDkm39WQ=";
  };

  sourceRoot = ".";

  # Older releases tar the binary under the CI runner's full build path, so
  # look it up by name instead of assuming where it sits
  installPhase = ''
    runHook preInstall
    install -Dm755 "$(find . -type f -name bennie)" $out/bin/bennie
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = {
    description = "Solid colour dynamic (dark + light) wallpapers for macOS";
    homepage = "https://github.com/dnlzro/bennie";
    changelog = "https://github.com/dnlzro/bennie/releases/tag/v${finalAttrs.version}";
    mainProgram = "bennie";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
  };
})
