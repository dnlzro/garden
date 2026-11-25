{ lib, inputs, ... }: {
  flake-file.inputs.treefmt-nix.url = "github:numtide/treefmt-nix";

  imports = lib.optional (inputs ? treefmt-nix) inputs.treefmt-nix.flakeModule;

  perSystem =
    { config, pkgs, ... }:
    lib.optionalAttrs (inputs ? treefmt-nix) {
      treefmt = {
        programs = {
          dprint = {
            enable = true;
            includes = [
              "*.md"
              "*.{json,jsonc}"
              "*.toml"
              "*.{sh,bash}"
            ];
            settings = {
              plugins =
                pkgs.dprint-plugins.getPluginList (
                  plugins: with plugins; [
                    dprint-plugin-markdown
                    dprint-plugin-json
                    dprint-plugin-toml
                  ]
                )
                ++ [
                  "${pkgs.callPackage ../../pkgs/by-name/dprint-plugin-shuck.nix { }}/plugin.wasm"
                ];
              markdown = {
                textWrap = "never";
              };
              json = {
                trailingCommas = "maintain";
              };
            };
          };
          nixfmt = {
            enable = true;
            package = pkgs.nixfmt-rs;
            strict = true;
          };
          statix.enable = true;
          # TODO: Add https://github.com/Swarsel/pedantix
        };
        # Generated files belong to their generators; see files.nix
        settings.excludes = [ "flake.nix" ] ++ config.files.paths or [ ];
        # Check formatting in `nix flake check`
        flakeCheck = true;
      };
    };
}
