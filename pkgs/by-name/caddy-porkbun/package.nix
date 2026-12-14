# Caddy with the Porkbun DNS provider (https://github.com/caddy-dns/porkbun),
# for ACME DNS challenges.
#
# NOTE: The hash covers the Go modules of both Caddy and the plugin, so it goes
# stale whenever nixpkgs bumps Caddy. The update script refreshes it (and bumps
# the plugin).
{
  caddy,
  gitMinimal,
  jq,
  lib,
  writeShellApplication,
}:
let
  sources = lib.importJSON ./sources.json;
in
(caddy.withPlugins {
  plugins = [ "github.com/caddy-dns/porkbun@${sources.porkbun}" ];
  inherit (sources) hash;
}).overrideAttrs
  (prevAttrs: {
    pname = "caddy-porkbun";

    passthru = prevAttrs.passthru // {
      updateScript = lib.getExe (writeShellApplication {
        name = "update-caddy-porkbun";
        runtimeInputs = [
          gitMinimal
          jq
        ];
        text = ''
          sources=$PWD/pkgs/by-name/caddy-porkbun/sources.json

          set_source() {
            jq --arg value "$2" ".$1 = \$value" "$sources" >"$sources.tmp"
            mv "$sources.tmp" "$sources"
          }

          tag=$(git ls-remote --tags --refs https://github.com/caddy-dns/porkbun 'v*' |
            sed 's|.*refs/tags/||' | sort -V | tail -n1)
          set_source porkbun "$tag"

          if ! log=$(nix build --no-link ".#$UPDATE_NIX_ATTR_PATH.src" 2>&1); then
            hash=$(sed -n 's/^ *got: *//p' <<<"$log")
            if [[ -z $hash ]]; then
              echo "$log" >&2
              exit 1
            fi
            set_source hash "$hash"
          fi
        '';
      });
    };

    meta = prevAttrs.meta // {
      description = "Caddy with the Porkbun DNS provider";
    };
  })
