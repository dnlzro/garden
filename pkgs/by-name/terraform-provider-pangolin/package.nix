{
  callPackage,
  terraform-providers,
}:
let
  version = "1.7.1";
in
(terraform-providers.mkProvider {
  owner = "stackopshq";
  repo = "terraform-provider-pangolin";
  rev = "v${version}";
  hash = "sha256-XEcE7YdAMmtGsD/C4njZ188JJdmCfB+nyQAW4npuN4k=";
  vendorHash = "sha256-cuK6e9jQgG031An+MBfmPle1C+65cvsy1SSW8eup1iE=";
  spdx = "MPL-2.0";
  homepage = "https://registry.terraform.io/providers/stackopshq/pangolin";
}).overrideAttrs
  (
    finalAttrs: prevAttrs: {
      # Set here so nix-update edits this file: it edits the file where `src`
      # and `version` are set
      inherit (prevAttrs) src version;

      patches = (prevAttrs.patches or [ ]) ++ [
        # Let a site's nice_id, newt_id, and newt_secret come from the config,
        # so Newt can have its credentials before the site exists
        ./site-credentials.patch
        # Let a private HTTP resource turn on HTTPS (ssl), which Pangolin
        # takes but the provider only reads
        ./site-resource-ssl.patch
        # Same as site-credentials.patch, but for a client's olm_id and
        # secret, so Pangolin's CLI can have its credentials before the
        # client exists
        ./client-credentials.patch
      ];

      passthru =
        prevAttrs.passthru
        // callPackage ../../build-support/terraform-provider-schema.nix { } {
          inherit finalAttrs prevAttrs;
          schema = ./schema.json;
        };

      meta = prevAttrs.meta // {
        description = "Terraform/OpenTofu provider for Pangolin";
      };
    }
  )
