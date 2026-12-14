{
  lib,
  nix-update-script,
  pocket-id-bin,
  terraform-providers,
}:
let
  version = "3.0.0";
in
(terraform-providers.mkProvider {
  owner = "pocket-id";
  repo = "terraform-provider-pocketid";
  rev = "v${version}";
  hash = "sha256-OfKzZgs1CNEXl+v8ObvTK9cAn55DNhHjRzdq7mjJLz8=";
  vendorHash = "sha256-/sX/UWb4I6vTltzf1uY6mLVHn28cO4NKN5uIaIMloVU=";
  spdx = "MIT";
  homepage = "https://registry.terraform.io/providers/pocket-id/pocketid";
}).overrideAttrs
  (prevAttrs: {
    # nix-update needs these set in this file to find it
    inherit (prevAttrs) src version;

    # mkProvider sets its own update script, which only works inside nixpkgs
    passthru = prevAttrs.passthru // {
      updateScript = nix-update-script {
        extraArgs = [
          "--use-github-releases"
          # Major version follows that of Pocket ID
          "--version-regex=v(${lib.versions.major pocket-id-bin.version}\\..*)"
        ];
      };
    };

    meta = prevAttrs.meta // {
      description = "Terraform/OpenTofu provider for Pocket ID";
    };
  })
