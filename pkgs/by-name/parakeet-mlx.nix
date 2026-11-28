{
  fetchPypi,
  ffmpeg,
  lib,
  nix-update-script,
  python3Packages,
}:
python3Packages.buildPythonApplication (finalAttrs: {
  pname = "parakeet-mlx";
  version = "0.8.0";

  src = fetchPypi {
    pname = "parakeet_mlx";
    inherit (finalAttrs) version;
    hash = "sha256-h+nkcT4plTdOsis1pdrMR1KP91E2EMq9cy1tldu1EDk=";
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
