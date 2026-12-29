{
  _7zz,
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pangolin-bin";
  version = "0.17.0";

  src = fetchurl {
    url = "https://github.com/fosrl/apple/releases/download/mac-${finalAttrs.version}/Pangolin_Installer_${finalAttrs.version}.dmg";
    hash = "sha256-u+uDszV6NNb3XNbqgtoi2otzbwTxloxylCE7zhHYOzE=";
  };

  nativeBuildInputs = [ _7zz ];
  unpackCmd = ''
    7zz x -snld "$curSrc"
  '';

  sourceRoot = ".";

  # The app is signed and notarized upstream, and changing anything inside the
  # bundle breaks the code signature and its PacketTunnel system extension
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications"
    cp -a Pangolin.app "$out/Applications/"
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--use-github-releases"
      # Skips the ios-* releases
      "--version-regex=mac-(.*)"
    ];
  };

  meta = {
    description = "Pangolin client for macOS";
    homepage = "https://github.com/fosrl/apple";
    changelog = "https://github.com/fosrl/apple/releases/tag/mac-${finalAttrs.version}";
    license = lib.licenses.agpl3Only;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
