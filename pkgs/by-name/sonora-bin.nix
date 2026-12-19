{
  _7zz,
  fetchurl,
  installShellFiles,
  lib,
  makeWrapper,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "sonora-bin";
  version = "0.55.0";

  src = fetchurl {
    url = "https://github.com/sonorahq/sonora/releases/download/v${finalAttrs.version}/sonora-v${finalAttrs.version}-macos.dmg";
    hash = "sha256-0d3C7kirjkTxkAckNNP6B8yySyHHx86mB57MYF0qW5E=";
  };

  nativeBuildInputs = [
    _7zz
    installShellFiles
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
    cp -a Sonora.app "$out/Applications/"
    # A wrapper rather than a symlink, so the binary still finds its bundle
    makeWrapper "$out/Applications/Sonora.app/Contents/MacOS/sonora" "$out/bin/sonora"
    installShellCompletion --cmd sonora \
      --bash Sonora.app/Contents/Resources/completions/sonora.bash \
      --fish Sonora.app/Contents/Resources/completions/sonora.fish \
      --zsh Sonora.app/Contents/Resources/completions/_sonora
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = {
    description = "Native, familiar music streaming client";
    homepage = "https://github.com/sonorahq/sonora";
    changelog = "https://github.com/sonorahq/sonora/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    mainProgram = "sonora";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
