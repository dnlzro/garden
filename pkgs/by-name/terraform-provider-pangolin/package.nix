{
  diffutils,
  jq,
  lib,
  nix-update-script,
  opentofu,
  runCommand,
  terraform-providers,
  writeShellScript,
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
    finalAttrs: prevAttrs:
    let
      source = lib.removePrefix "registry.terraform.io/" prevAttrs.passthru.provider-source-address;
    in
    {
      # nix-update needs these set in this file to find it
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

      passthru = prevAttrs.passthru // {
        # NOTE: Vendored in ./schema.json rather than imported from schemaDump,
        # which would be import-from-derivation; evaluating would mean building
        # and running the provider (on the target's platform) first
        schema = lib.importJSON ./schema.json;

        # Build schema.json in declarative-runtime's format; see:
        # https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/flake.nix#L244
        schemaDump =
          runCommand "terraform-provider-pangolin-${finalAttrs.version}-schema.json"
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
          runCommand "terraform-provider-pangolin-schema-current" { nativeBuildInputs = [ diffutils ]; }
            ''
              if ! diff -u ${./schema.json} ${finalAttrs.passthru.schemaDump}; then
                echo >&2
                echo "pkgs/by-name/terraform-provider-pangolin/schema.json is out of date; to refresh it, run:" >&2
                echo "  install -m 644 \"\$(nix build --no-link --print-out-paths .#terraform-provider-pangolin.schemaDump)\" pkgs/by-name/terraform-provider-pangolin/schema.json" >&2
                exit 1
              fi
              touch "$out"
            '';

        updateScript = writeShellScript "update-terraform-provider-pangolin" ''
          set -euo pipefail

          ${
            lib.escapeShellArgs (nix-update-script {
              extraArgs = [ "--use-github-releases" ];
            })
          } "$@"

          attr=''${UPDATE_NIX_ATTR_PATH:-terraform-provider-pangolin}
          file=pkgs/by-name/terraform-provider-pangolin/schema.json
          new=$(nix eval --raw ".#$attr.version")
          if [[ $(${lib.getExe jq} -r .version "$file") != "$new" ]]; then
            echo "refreshing $file for $new"
            install -m 644 "$(nix build --no-link --print-out-paths ".#$attr.schemaDump")" "$file"
          fi
        '';
      };

      meta = prevAttrs.meta // {
        description = "Terraform/OpenTofu provider for Pangolin";
      };
    }
  )
