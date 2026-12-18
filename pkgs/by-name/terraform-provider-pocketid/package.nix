{
  callPackage,
  lib,
  pocket-id-bin,
  terraform-providers,
}:
let
  version = "3.1.0";
in
(terraform-providers.mkProvider {
  owner = "pocket-id";
  repo = "terraform-provider-pocketid";
  rev = "v${version}";
  hash = "sha256-WG2MmgojOd0FDYtap3KBh8WJv4Wt2ZK1oLmNnMnG5FI=";
  vendorHash = "sha256-dX3VW+4k/4A++qU3Z48jKQzxXYZyKZineTdXFNHWyzQ=";
  spdx = "MIT";
  homepage = "https://registry.terraform.io/providers/pocket-id/pocketid";
}).overrideAttrs
  (
    finalAttrs: prevAttrs: {
      # Set here so nix-update edits this file: it edits the file where `src`
      # and `version` are set
      inherit (prevAttrs) src version;

      passthru =
        prevAttrs.passthru
        // callPackage ../../build-support/terraform-provider-schema.nix { } {
          inherit finalAttrs prevAttrs;
          schema = ./schema.json;
          nixUpdateArgs = [
            # The provider's major version has to match Pocket ID's
            "--version-regex=v(${lib.versions.major pocket-id-bin.version}\\..*)"
          ];
        };

      meta = prevAttrs.meta // {
        description = "Terraform/OpenTofu provider for Pocket ID";
      };
    }
  )
