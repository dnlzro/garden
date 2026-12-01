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
  version = "0.31.0";

  src = fetchurl {
    url = "https://github.com/vicinaehq/vicinae/releases/download/v${finalAttrs.version}/Vicinae.dmg";
    hash = "sha256-DgzsbpPe7pilVznQH9PNv0z46hQCd9pASt/HMD4OMmg=";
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
    # Set `description` explicitly
    #
    # Nix takes `meta.position` from where `description` is defined, so without
    # this line, the position points at nixpkgs' vicinae. nix-update then edits
    # the wrong file, and nix-update-script skips the version bump.
    inherit (vicinae.meta) description;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
