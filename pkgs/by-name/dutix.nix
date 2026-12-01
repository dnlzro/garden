{
  buildGoModule,
  fetchFromGitHub,
  go_1_27,
  lib,
  nix-update-script,
}:
(buildGoModule.override { go = go_1_27; }) (finalAttrs: {
  pname = "dutix";
  version = "0.5.1";

  src = fetchFromGitHub {
    owner = "jackchuka";
    repo = "dutix";
    tag = "v${finalAttrs.version}";
    hash = "sha256-spaVQzBzeBCy2z24RhAAPK1NKjOFfqJ2tx0q/VRlYeM=";
  };

  vendorHash = "sha256-fLe3UzsN7uM5GKdoGY5ag9+H+Fav51ZcK1J/h5hYDes=";

  subPackages = [ "cmd/dutix" ];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/jackchuka/dutix/internal/version.Version=${finalAttrs.version}"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Manage default apps for file extensions, UTIs and URL schemes on macOS";
    homepage = "https://github.com/jackchuka/dutix";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "dutix";
  };
})
