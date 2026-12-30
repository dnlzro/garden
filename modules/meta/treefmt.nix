{ lib, inputs, ... }: {
  flake-file.inputs.treefmt-nix.url = "github:numtide/treefmt-nix";

  imports = lib.optional (inputs ? treefmt-nix) inputs.treefmt-nix.flakeModule;

  garden.optionalInputs.treefmt-nix.leavesOut = [ "`nix fmt`" ];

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
                    dprint-plugin-json
                    dprint-plugin-toml
                  ]
                )
                ++ [
                  "${pkgs.callPackage ../../pkgs/by-name/dprint-plugin-markdown.nix { }}/plugin.wasm"
                  "${pkgs.callPackage ../../pkgs/by-name/dprint-plugin-shuck.nix { }}/plugin.wasm"
                ];
              markdown = {
                textWrap = "never";
                "table.cellPadding" = "space";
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
        };
        settings.excludes = [
          ".agents/**"
          # T3 Code puts this on one line whenever it saves its settings
          "modules/aspects/apps/ai/t3code/client-settings.json"
        ]
        # flake-file's and the files input's checks fail if treefmt reformats
        # the files they generate
        ++ [ "flake.nix" ]
        ++ config.files.paths or [ ];
        flakeCheck = true;
      };
    };
}
