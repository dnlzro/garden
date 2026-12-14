{
  fetchurl,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pocket-id-bin";
  version = "3.1.0";

  src = fetchurl {
    url = "https://github.com/pocket-id/pocket-id/releases/download/v${finalAttrs.version}/pocket-id_linux_amd64";
    hash = "sha256-fuHcFz8zZqQTN5gUODASHWCdLGXykO/23/TerK2dYjc=";
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/pocket-id"
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = {
    description = "OIDC provider with passkeys support";
    homepage = "https://pocket-id.org";
    changelog = "https://github.com/pocket-id/pocket-id/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.bsd2;
    mainProgram = "pocket-id";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
  };
})
