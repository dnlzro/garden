{
  _7zz,
  fetchurl,
  lib,
  makeWrapper,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ardia-bin";
  version = "0.2.51";

  src = fetchurl {
    url = "https://github.com/ardia-browser/ardia/releases/download/v${finalAttrs.version}/Ardia-${finalAttrs.version}.dmg";
    hash = "sha256-hWR9nWSHdjNItRygKPOm9kYizq+MpJJtCV6EdLjPd5A=";
  };

  nativeBuildInputs = [
    _7zz
    makeWrapper
  ];
  unpackCmd = ''
    7zz x -snld "$curSrc"
  '';

  sourceRoot = ".";

  # The app is signed and notarized upstream, and changing anything inside the
  # bundle breaks the code signature
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -a Ardia.app "$out/Applications/"
    # A wrapper rather than a symlink, so the binary still finds its bundle
    makeWrapper "$out/Applications/Ardia.app/Contents/MacOS/Ardia" "$out/bin/ardia"
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--use-github-releases"
      # Skips the engine-*, windows-engine-*, and series-base-* releases
      "--version-regex=v(.*)"
    ];
  };

  meta = {
    description = "Chromium browser with a sidebar, uBlock Origin, and a CLI for agents";
    homepage = "https://ardia.dev";
    changelog = "https://github.com/ardia-browser/ardia/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    mainProgram = "ardia";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    # The x86_64 build ships as a separate DMG
    platforms = [ "aarch64-darwin" ];
  };
})
