{
  fetchurl,
  lib,
  nix-update,
  stdenvNoCC,
  writeShellScript,
}:
let
  inherit (stdenvNoCC.hostPlatform) system;

  arch =
    {
      aarch64-linux = "arm64";
      x86_64-linux = "amd64";
    }
    .${system} or (throw "pocket-id-bin: unsupported system ${system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pocket-id-bin";
  version = "3.1.0";

  src = fetchurl {
    url = "https://github.com/pocket-id/pocket-id/releases/download/v${finalAttrs.version}/pocket-id_linux_${arch}";
    hash =
      {
        aarch64-linux = "sha256-5wxzPJBQMRs+1Jf3YGMiDkcqMMKCmG2uTuw7Ios9F10=";
        x86_64-linux = "sha256-fuHcFz8zZqQTN5gUODASHWCdLGXykO/23/TerK2dYjc=";
      }
      .${system};
  };

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/pocket-id"
    runHook postInstall
  '';

  passthru.updateScript = writeShellScript "update-pocket-id-bin" ''
    ${lib.getExe nix-update} --flake --system x86_64-linux --use-github-releases pocket-id-bin
    ${lib.getExe nix-update} --flake --system aarch64-linux --version skip pocket-id-bin
  '';

  meta = {
    description = "OIDC provider with passkeys support";
    homepage = "https://pocket-id.org";
    changelog = "https://github.com/pocket-id/pocket-id/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.bsd2;
    mainProgram = "pocket-id";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [
      "aarch64-linux"
      "x86_64-linux"
    ];
  };
})
