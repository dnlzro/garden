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
  version = "0.31.1";

  src = fetchurl {
    url = "https://github.com/vicinaehq/vicinae/releases/download/v${finalAttrs.version}/Vicinae.dmg";
    hash = "sha256-ysaibIXxKsnOVDfToVdlLnDnFexf17eX1awmrnjm6Qc=";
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
    # NOTE: `mkDerivation` takes `meta.position` from where `description` is
    # set. Without this line, it points at nixpkgs' vicinae, and `update` skips
    # this package as an override of nixpkgs (see pkgs/by-name/update).
    inherit (vicinae.meta) description;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
