{
  fetchzip,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "cultivar";
  version = "2.000";

  # Use the prebuilt release zip rather than building with gftools, so a
  # nixpkgs bump doesn't force the fonts to be rebuilt.
  src = fetchzip {
    url = "https://github.com/dnlzro/cultivar/releases/download/v${finalAttrs.version}/Cultivar-${finalAttrs.version}.zip";
    hash = "sha256-6kfVaHNcxbOz8wPxrMHIFQTNj6V/kNrKy0BQ0+gjLFc=";
    stripRoot = false;
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/fonts/truetype
    install -m444 fonts/variable/*.ttf fonts/ttf/*.ttf $out/share/fonts/truetype/
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { extraArgs = [ "--use-github-releases" ]; };

  meta = {
    description = "Typeface made for developers";
    homepage = "https://github.com/dnlzro/cultivar";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})
