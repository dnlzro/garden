# Caddy with the Porkbun DNS provider (https://github.com/caddy-dns/porkbun),
# for ACME DNS challenges.
#
# NOTE: The hash covers the Go modules of both Caddy and the plugin, so it goes
# stale whenever nixpkgs bumps Caddy. The update script bumps the plugin, then
# has nix-update refresh the hash.
{
  caddy,
  gitMinimal,
  gnused,
  lib,
  nix-update-script,
  writeShellApplication,
}:
let
  porkbun = "v0.3.1";
in
(caddy.withPlugins {
  plugins = [ "github.com/caddy-dns/porkbun@${porkbun}" ];
  hash = "sha256-YwOZ6e/k4kHk1b88MOejEr0Oa610ogeGPZc0QJxfek8=";
}).overrideAttrs
  (prevAttrs: {
    pname = "caddy-porkbun";
    # nix-update needs these set in this file to find it
    inherit (prevAttrs) src version;

    passthru = prevAttrs.passthru // {
      updateScript = lib.getExe (writeShellApplication {
        name = "update-caddy-porkbun";
        runtimeInputs = [
          gitMinimal
          gnused
        ];
        text = ''
          tag=$(git ls-remote --tags --refs https://github.com/caddy-dns/porkbun 'v*' |
            sed 's|.*refs/tags/||' | sort -V | tail -n1)
          sed -i "s|^  porkbun = .*|  porkbun = \"$tag\";|" pkgs/by-name/caddy-porkbun.nix

          # The version is Caddy's (which nixpkgs sets), so only change the hash
          exec ${
            lib.escapeShellArgs (nix-update-script {
              extraArgs = [ "--version=skip" ];
            })
          }
        '';
      });
    };

    meta = prevAttrs.meta // {
      description = "Caddy with the Porkbun DNS provider";
    };
  })
