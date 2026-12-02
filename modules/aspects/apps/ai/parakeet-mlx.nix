{
  aspectPath,
  lib,
  inputs,
  ...
}:
let
  description = ''
    parakeet-mlx speech-to-text (`pk`), bundled with the parakeet-tdt-0.6b-v2
    model so it works offline.
  '';
in
{
  flake-file.inputs.nix-hug.url = "github:eordano/nix-hug";

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      {
        pkgs,
        self',
        system,
        ...
      }:
      let
        nix-hug-lib = inputs.nix-hug.lib.${system};
        parakeet-model = nix-hug-lib.fetchModel {
          url = "https://huggingface.co/mlx-community/parakeet-tdt-0.6b-v2";
          rev = "8ae155301e23d820d82aa60d24817c900e69e487";
          fileTreeHash = "sha256-b5vV2rIWY2sDnKWZ/Fd/qRjEQInHp/alCzqO4/h0GbY=";
          gitRepoHash = "sha256-icM67L3FZgK5Q+Wd1l2F0DVypYnRHwd3hUpsDBDP8/A=";
        };
        hf-hub-cache = nix-hug-lib.buildCache { models = [ parakeet-model ]; };
        parakeet-mlx-wrapped = pkgs.symlinkJoin {
          name = "parakeet-mlx-with-parakeet-tdt-0.6b-v2";
          paths = [ self'.packages.parakeet-mlx ];
          buildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/parakeet-mlx \
              --set HF_HUB_CACHE "${hf-hub-cache}" \
              --set HF_HUB_OFFLINE "1" \
              --set TRANSFORMERS_OFFLINE "1" \
              --set PARAKEET_MODEL "mlx-community/parakeet-tdt-0.6b-v2"
          '';
        };
      in
      {
        home.packages = [ parakeet-mlx-wrapped ];

        home.shellAliases = {
          pk = "parakeet-mlx";
        };
      };
  };
}
