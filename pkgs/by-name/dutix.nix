{
  buildGoModule,
  fetchFromGitHub,
  go_1_27,
  lib,
  nix-update-script,
}:
(buildGoModule.override { go = go_1_27; }) (finalAttrs: {
  pname = "dutix";
  version = "0.5.3";

  src = fetchFromGitHub {
    owner = "jackchuka";
    repo = "dutix";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Jc/o9yDfpdPS1SttbVA3qSVRvAAuaickYWJ0l+8lnUo=";
  };

  vendorHash = "sha256-dKC3++D44jYECKVXa4bxPTwOmxnbnVE/tu0Yu84E2cg=";

  subPackages = [ "cmd/dutix" ];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/jackchuka/dutix/internal/version.Version=${finalAttrs.version}"
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Manage default apps for file extensions, UTIs, and URL schemes on macOS";
    homepage = "https://github.com/jackchuka/dutix";
    license = lib.licenses.mit;
    platforms = lib.platforms.darwin;
    mainProgram = "dutix";
  };
})
