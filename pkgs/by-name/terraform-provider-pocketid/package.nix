{
  diffutils,
  jq,
  lib,
  nix-update-script,
  opentofu,
  pocket-id-bin,
  runCommand,
  terraform-providers,
  writeShellScript,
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
  (
    finalAttrs: prevAttrs:
    let
      # How Terraform configs name the provider: pocket-id/pocketid
      source = lib.removePrefix "registry.terraform.io/" prevAttrs.passthru.provider-source-address;
    in
    {
      # nix-update needs these set in this file to find it
      inherit (prevAttrs) src version;

      passthru = prevAttrs.passthru // {
        # NOTE: Vendored in ./schema.json rather than imported from schemaDump,
        # which would be import-from-derivation; evaluating would mean building
        # and running the provider (on the target's platform) first
        schema = lib.importJSON ./schema.json;

        # Build schema.json in declarative-runtime's format; see:
        # https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/flake.nix#L244
        schemaDump =
          runCommand "terraform-provider-pocketid-${finalAttrs.version}-schema.json"
            {
              nativeBuildInputs = [
                (opentofu.withPlugins (_: [ finalAttrs.finalPackage ]))
                jq
              ];
            }
            ''
              export HOME=$PWD TF_IN_AUTOMATION=1 TF_INPUT=0
              echo '{"terraform":{"required_providers":{"p":{"source":"${source}","version":"${finalAttrs.version}"}}}}' > main.tf.json
              tofu init -no-color -input=false
              tofu providers schema -json \
                | jq -S --indent 2 --arg s ${source} --arg v ${finalAttrs.version} '
                    { format_version: .format_version, source: $s, version: $v,
                      resource_schemas: (.provider_schemas | to_entries[0].value.resource_schemas) }' \
                > "$out"
            '';

        # Fails if ./schema.json no longer matches what the provider says,
        # e.g. after a change to a patch. (updateScript only refreshes it
        # when the version changes.)
        tests.schema-current =
          runCommand "terraform-provider-pocketid-schema-current" { nativeBuildInputs = [ diffutils ]; }
            ''
              if ! diff -u ${./schema.json} ${finalAttrs.passthru.schemaDump}; then
                echo >&2
                echo "pkgs/by-name/terraform-provider-pocketid/schema.json is out of date; to refresh it, run:" >&2
                echo "  install -m 644 \"\$(nix build --no-link --print-out-paths .#terraform-provider-pocketid.schemaDump)\" pkgs/by-name/terraform-provider-pocketid/schema.json" >&2
                exit 1
              fi
              touch "$out"
            '';

        updateScript = writeShellScript "update-terraform-provider-pocketid" ''
          set -euo pipefail

          ${
            lib.escapeShellArgs (nix-update-script {
              extraArgs = [
                "--use-github-releases"
                # Major version follows that of Pocket ID
                "--version-regex=v(${lib.versions.major pocket-id-bin.version}\\..*)"
              ];
            })
          } "$@"

          attr=''${UPDATE_NIX_ATTR_PATH:-terraform-provider-pocketid}
          file=pkgs/by-name/terraform-provider-pocketid/schema.json
          new=$(nix eval --raw ".#$attr.version")
          if [[ $(${lib.getExe jq} -r .version "$file") != "$new" ]]; then
            echo "refreshing $file for $new"
            install -m 644 "$(nix build --no-link --print-out-paths ".#$attr.schemaDump")" "$file"
          fi
        '';
      };

      meta = prevAttrs.meta // {
        description = "Terraform/OpenTofu provider for Pocket ID";
      };
    }
  )
