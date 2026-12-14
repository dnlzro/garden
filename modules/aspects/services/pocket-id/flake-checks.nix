{ inputs, lib, ... }:
{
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
        # NOTE: The VM test isn't in checks, so `nix flake check` (and with
        # it, the nightly update job) doesn't run it; it's slow. Run it with
        # `nix build .#legacyPackages.x86_64-linux.pocket-id-runtime`.
        legacyPackages = lib.optionalAttrs (all ? ${vmTest}) { ${vmTest} = all.${vmTest}; };
      }
    );
}
