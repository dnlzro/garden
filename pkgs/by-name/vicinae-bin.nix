{
  _7zz,
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
  vicinae,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "vicinae-bin";
  version = "0.30.1";

  src = fetchurl {
    url = "https://github.com/vicinaehq/vicinae/releases/download/v${finalAttrs.version}/Vicinae.dmg";
    hash = "sha256-tpuErhox1r97U2SgjNCevURofZfeRTkcf50w0Js+BSg=";
  };

  nativeBuildInputs = [ _7zz ];
  unpackCmd = ''
    7zz x -snld "$curSrc"
  '';

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/{Applications,bin}
    cp -a Vicinae.app $out/Applications
    ln -s $out/Applications/Vicinae.app/Contents/MacOS/vicinae-cli $out/bin/vicinae
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = vicinae.meta // {
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
