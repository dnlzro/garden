{
  lib,
  fetchFromGitHub,
  nix-update-script,
  stdenv,
  swift,
  swiftpm,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "bennie";
  version = "0.1.1";

  src = fetchFromGitHub {
    owner = "dnlzro";
    repo = "bennie";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Wm+dq4N1W9v8viOqe9nWCHluigj5Qy05Wbfk7MCFLgI=";
  };

  nativeBuildInputs = [
    swift
    swiftpm
  ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Solid colour dynamic (dark + light) wallpapers for macOS";
    homepage = "https://github.com/dnlzro/bennie";
    platforms = lib.platforms.darwin;
    mainProgram = "bennie";
  };
})
