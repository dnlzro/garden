{
  autoPatchelfHook,
  fetchurl,
  lib,
  libheif,
  stdenv,
}:
let
  inherit (stdenv.hostPlatform) system;

  arch =
    {
      aarch64-linux = "arm64";
      x86_64-linux = "amd64";
    }
    .${system} or (throw "corten-matrix-bin: unsupported system ${system}");
in
stdenv.mkDerivation (finalAttrs: {
  pname = "corten-matrix-bin";
  version = "2.2.3";

  src = fetchurl {
    url = "https://corten-matrix.com/dl/${finalAttrs.version}/corten-matrix-linux-${arch}";
    hash =
      {
        aarch64-linux = "sha256-6Tsr/B0HnMEga94y/gP5j0zmese/e5Jq5v773tYhyms=";
        x86_64-linux = "sha256-VB4muTdRPHFLYrM/x+Bc7aL4tMrHq72Ra5MSgek6ip8=";
      }
      .${system};
  };

  dontUnpack = true;

  nativeBuildInputs = [ autoPatchelfHook ];

  # The bridge loads libheif with dlopen() to convert HEIC images
  runtimeDependencies = [ (lib.getLib libheif) ];

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/corten-matrix"
    runHook postInstall
  '';

  meta = {
    description = "Matrix to iMessage puppeting bridge";
    homepage = "https://corten-matrix.com";
    changelog = "https://corten-matrix.com/download.html#v${finalAttrs.version}";
    # PolyForm Strict 1.0.0 with extra permissions
    license = lib.licenses.unfree;
    mainProgram = "corten-matrix";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = [
      "aarch64-linux"
      "x86_64-linux"
    ];
  };
})
