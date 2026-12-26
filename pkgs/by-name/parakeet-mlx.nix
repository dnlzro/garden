{
  fetchPypi,
  ffmpeg,
  lib,
  nix-update-script,
  python3,
}:
let
  # librosa needs scikit-learn, which needs narwhals. narwhals' tests pull in
  # geos and fakeredis, whose own tests fail on macOS, and nothing here needs
  # either one otherwise. Skipping narwhals' tests leaves them both out.
  # TODO: Go back to plain python3Packages once those build on macOS again. For
  # fakeredis, see https://github.com/NixOS/nixpkgs/issues/607050
  python3Packages =
    (python3.override {
      packageOverrides = _final: prev: {
        narwhals = prev.narwhals.overridePythonAttrs { doCheck = false; };
      };
    }).pkgs;
in
python3Packages.buildPythonApplication (finalAttrs: {
  pname = "parakeet-mlx";
  version = "0.8.2";

  src = fetchPypi {
    pname = "parakeet_mlx";
    inherit (finalAttrs) version;
    hash = "sha256-/kfJWlIsyGvQAONsTMLORdDOe0syNhmsDrp0yOO0DfM=";
  };

  pyproject = true;

  build-system = with python3Packages; [
    setuptools
    wheel
  ];

  dependencies = with python3Packages; [
    dacite
    huggingface-hub
    librosa
    mlx
    numpy
    rich
    typer
    typing-extensions
  ];

  makeWrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [ ffmpeg ])
  ];

  pythonImportsCheck = [ "parakeet_mlx" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Nvidia Parakeet ASR models for Apple Silicon via MLX";
    homepage = "https://github.com/senstella/parakeet-mlx";
    license = lib.licenses.asl20;
    platforms = [ "aarch64-darwin" ];
    mainProgram = "parakeet-mlx";
  };
})
