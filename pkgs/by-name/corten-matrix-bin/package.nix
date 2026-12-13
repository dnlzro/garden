{
  autoPatchelfHook,
  curl,
  fetchurl,
  jq,
  lib,
  libheif,
  minisign,
  stdenv,
  writeShellApplication,
}:
let
  sources = lib.importJSON ./sources.json;

  arches = {
    aarch64-linux = "arm64";
    x86_64-linux = "amd64";
  };
  arch =
    arches.${stdenv.hostPlatform.system}
      or (throw "corten-matrix-bin: unsupported system ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation (finalAttrs: {
  pname = "corten-matrix-bin";
  inherit (sources) version;

  src = fetchurl {
    url = "https://corten-matrix.com/dl/${finalAttrs.version}/corten-matrix-linux-${arch}";
    sha256 = sources.sha256.${stdenv.hostPlatform.system};
  };

  dontUnpack = true;

  nativeBuildInputs = [ autoPatchelfHook ];

  # The bridge loads libheif with dlopen() to convert HEIC images.
  runtimeDependencies = [ (lib.getLib libheif) ];

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/corten-matrix"
    runHook postInstall
  '';

  passthru.updateScript = lib.getExe (writeShellApplication {
    name = "update-corten-matrix-bin";
    runtimeInputs = [
      curl
      jq
      minisign
    ];
    text = ''
      sources=$PWD/pkgs/by-name/corten-matrix-bin/sources.json
      cd "$(mktemp -d)"

      version=$(curl -fsSL https://corten-matrix.com/latest.json | jq -r .tag_name)
      curl -fsSLO "https://corten-matrix.com/dl/$version/SHA256SUMS"
      curl -fsSLO "https://corten-matrix.com/dl/$version/SHA256SUMS.minisig"
      minisign -Vm SHA256SUMS -P RWTdYrdZOjL/crDqHOabgs1ZmAiaEKMbGJDm+4dypLR90VMF+SBjSRvZ

      # shellcheck disable=SC2016
      jq -Rn --arg version "$version" --argjson arches ${lib.escapeShellArg (builtins.toJSON arches)} '
        [inputs | split("  ") | {(.[1]): .[0]}] | add as $sums
        | {$version, sha256: ($arches | map_values($sums["corten-matrix-linux-" + .]))}
      ' SHA256SUMS >"$sources"
    '';
  });

  meta = {
    description = "Matrix to iMessage puppeting bridge";
    homepage = "https://corten-matrix.com";
    changelog = "https://corten-matrix.com/download.html#v${finalAttrs.version}";
    # The license is PolyForm Strict 1.0.0 with extra permissions
    license = lib.licenses.unfree;
    mainProgram = "corten-matrix";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.attrNames sources.sha256;
  };
})
