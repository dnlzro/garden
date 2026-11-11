{
  fetchFromGitHub,
  lib,
  nix-update-script,
  python3Packages,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "cultivar";
  version = "2.000";

  src = fetchFromGitHub {
    owner = "dnlzro";
    repo = "cultivar";
    rev = "v${finalAttrs.version}";
    hash = "sha256-VAflzwj5z5kZ3XXO+9Cyel2inM8uxiiLbwnUHQaBKhw=";
  };

  nativeBuildInputs = [ python3Packages.gftools ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild
    rm -rf fonts
    printf '\nbuildWebfont: false\nbuildOTF: false\n' >> sources/config.yaml
    gftools builder sources/config.yaml
    runHook postBuild
  '';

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
