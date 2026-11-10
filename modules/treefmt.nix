{ lib, inputs, ... }: {
  flake-file.inputs.treefmt-nix.url = "github:numtide/treefmt-nix";

  imports = lib.optional (inputs ? treefmt-nix) inputs.treefmt-nix.flakeModule;

  perSystem =
    { pkgs, ... }:
    lib.optionalAttrs (inputs ? treefmt-nix) {
      treefmt = {
        programs = {
          dprint = {
            enable = true;
            includes = [ "*.md" ];
            settings = {
              plugins = pkgs.dprint-plugins.getPluginList (plugins: with plugins; [ dprint-plugin-markdown ]);
              markdown = {
                textWrap = "never";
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
        settings.excludes = [ "flake.nix" ];
      };
    };
}
