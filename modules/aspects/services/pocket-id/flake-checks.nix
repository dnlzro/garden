{ inputs, lib, ... }:
{
  garden.optionalInputs.declarative-runtime.leavesOut = [ "Pocket ID's runtime checks" ];

  perSystem =
    { pkgs, self', ... }:
    lib.optionalAttrs (inputs ? declarative-runtime) (
      let
        all = import ./_runtime/checks.nix {
          inherit pkgs;
          sources = {
            inherit (inputs) declarative-runtime;
            inherit (inputs.declarative-runtime.inputs) nix-tf-schema;
            provider = self'.packages.terraform-provider-pocketid;
          };
          package = self'.packages.pocket-id-bin or null;
        };
        vmTest = "pocket-id-runtime";
      in
      {
        checks = removeAttrs all [ vmTest ];
        # NOTE: The VM test is slow, so it's in `legacyPackages`, not in
        # `checks`, which `nix flake check` and the nightly update job run.
        # Build it with
        # `nix build .#legacyPackages.x86_64-linux.pocket-id-runtime`.
        legacyPackages = lib.optionalAttrs (all ? ${vmTest}) { ${vmTest} = all.${vmTest}; };
      }
    );
}
