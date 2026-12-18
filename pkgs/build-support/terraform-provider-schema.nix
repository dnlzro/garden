# The passthru that vendors a Terraform provider's schema in schema.json, next
# to its package.nix, and keeps it current. Lives outside pkgs/by-name so it
# isn't picked up as a package. Use it from overrideAttrs:
#
#   passthru =
#     prevAttrs.passthru
#     // callPackage ../../build-support/terraform-provider-schema.nix { } {
#       inherit finalAttrs prevAttrs;
#       schema = ./schema.json;
#     };
{
  diffutils,
  jq,
  lib,
  nix-update-script,
  opentofu,
  runCommand,
  writeShellScript,
}:
{
  finalAttrs,
  prevAttrs,
  schema,
  # Passed to nix-update after --use-github-releases
  nixUpdateArgs ? [ ],
}:
let
  inherit (finalAttrs) pname version;
  # How Terraform configs name the provider, like pocket-id/pocketid
  source = lib.removePrefix "registry.terraform.io/" prevAttrs.passthru.provider-source-address;
  schemaPath = "pkgs/by-name/${pname}/schema.json";
in
{
  # NOTE: Vendored in schema.json rather than imported from schemaDump, which
  # would be import-from-derivation; evaluating would mean building and running
  # the provider (on the target's platform) first
  schema = lib.importJSON schema;

  # Build schema.json in declarative-runtime's format; see:
  # https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/modules/lib/tf-schema.nix#L65-L66
  schemaDump =
    runCommand "${pname}-${version}-schema.json"
      {
        nativeBuildInputs = [
          (opentofu.withPlugins (_: [ finalAttrs.finalPackage ]))
          jq
        ];
      }
      ''
        export HOME=$PWD TF_IN_AUTOMATION=1 TF_INPUT=0
        echo '{"terraform":{"required_providers":{"p":{"source":"${source}","version":"${version}"}}}}' > main.tf.json
        tofu init -no-color -input=false
        tofu providers schema -json \
          | jq -S --indent 2 --arg s ${source} --arg v ${version} '
              { format_version: .format_version, source: $s, version: $v,
                resource_schemas: (.provider_schemas | to_entries[0].value.resource_schemas) }' \
          > "$out"
      '';

  tests.schema-current =
    runCommand "${pname}-schema-current" { nativeBuildInputs = [ diffutils ]; }
      ''
        if ! diff -u ${schema} ${finalAttrs.passthru.schemaDump}; then
          echo >&2
          echo "${schemaPath} is out of date; to refresh it, run:" >&2
          echo "  install -m 644 \"\$(nix build --no-link --print-out-paths .#${pname}.schemaDump)\" ${schemaPath}" >&2
          exit 1
        fi
        touch "$out"
      '';

  updateScript = writeShellScript "update-${pname}" ''
    set -euo pipefail

    ${
      lib.escapeShellArgs (nix-update-script {
        extraArgs = [ "--use-github-releases" ] ++ nixUpdateArgs;
      })
    } "$@"

    attr=''${UPDATE_NIX_ATTR_PATH:-${pname}}
    file=${schemaPath}
    new=$(nix eval --raw ".#$attr.version")
    if [[ $(${lib.getExe jq} -r .version "$file") != "$new" ]]; then
      echo "refreshing $file for $new"
      install -m 644 "$(nix build --no-link --print-out-paths ".#$attr.schemaDump")" "$file"
    fi
  '';
}
