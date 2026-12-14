{ inputs, lib, ... }:
{
  perSystem =
    { pkgs, self', ... }:
    lib.optionalAttrs (inputs ? declarative-runtime) {
      legacyPackages = lib.optionalAttrs (self'.packages ? pocket-id-bin) {
        pocket-id-runtime-test = import ./_runtime/test.nix {
          inherit pkgs;
          module = import ./_runtime/module.nix {
            inherit (inputs) declarative-runtime;
            inherit (inputs.declarative-runtime.inputs) nix-tf-schema;
            provider = self'.packages.terraform-provider-pocketid;
          };
          package = self'.packages.pocket-id-bin;
        };
      };
    };
}
