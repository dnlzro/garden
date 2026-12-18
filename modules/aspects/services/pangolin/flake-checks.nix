{ inputs, lib, ... }:
{
  garden.optionalInputs.declarative-runtime.leavesOut = [ "Pangolin's runtime checks" ];

  perSystem =
    { pkgs, self', ... }:
    lib.optionalAttrs (inputs ? declarative-runtime) (
      let
        all = import ./_runtime/checks.nix {
          inherit pkgs;
          sources = {
            inherit (inputs) declarative-runtime;
            inherit (inputs.declarative-runtime.inputs) nix-tf-schema;
            provider = self'.packages.terraform-provider-pangolin;
          };
        };
        vmTest = "pangolin-runtime";
      in
      {
        # Keep the slow VM test out of checks, so `nix flake check` doesn't
        # run it. Run it manually with:
        #
        #   nix build .#legacyPackages.x86_64-linux.pangolin-runtime
        #
        checks = removeAttrs all [ vmTest ];
        legacyPackages = lib.optionalAttrs (all ? ${vmTest}) { ${vmTest} = all.${vmTest}; };
      }
    );
}
