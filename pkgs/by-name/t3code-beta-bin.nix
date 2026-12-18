{
  fetchurl,
  lib,
  makeWrapper,
  nix-update-script,
  stdenvNoCC,
  undmg,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "t3code-beta-bin";
  version = "0.1.16";

  src = fetchurl {
    url = "https://github.com/pingdotgg/t3code/releases/download/v${finalAttrs.version}/T3-Code-${finalAttrs.version}-arm64.dmg";
    hash = "sha256-1CJb3dd2rou1+hveQntSiaFTE/K9pcuoY3iiSULDqeY=";
  };

  nativeBuildInputs = [
    undmg
    makeWrapper
  ];

  sourceRoot = ".";

  # The app is signed and notarized upstream, and rewriting shebangs inside the
  # bundle breaks the code signature
  dontPatchShebangs = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -a "T3 Code (Beta).app" "$out/Applications/"
    makeWrapper "$out/Applications/T3 Code (Beta).app/Contents/MacOS/T3 Code (Beta)" "$out/bin/t3code" \
      --set T3CODE_DISABLE_AUTO_UPDATE "true"
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--use-github-releases"
      "--version-regex=v(.*)"
    ];
  };

  meta = {
    description = "T3 Code, a desktop GUI for coding agents (beta)";
    homepage = "https://github.com/pingdotgg/t3code";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
    mainProgram = "t3code";
  };
})
