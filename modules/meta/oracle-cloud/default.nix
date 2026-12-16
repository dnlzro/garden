# Provision hosts as VMs on Oracle Cloud (see core.oracle-cloud).
#
# From the devshell, with your security key plugged in:
#
#   provision-oracle-cloud <host>
#
# After showing you the plan, it applies the OpenTofu configuration in
# ./terraform.nix, which covers every Oracle host at once. If that creates a new
# VM, it then waits for Ubuntu to boot and replaces it with NixOS using
# `install-host` (see ../install-host). It never reinstalls a VM that already
# existed.
#
# Run it without specifying a host to only apply changes (e.g., to open a port
# that a host's firewall now allows). Extra arguments go to install-host.
#
# NOTE: The state is kept in Pleasance, at oracle-cloud/terraform.tfstate. It
# has no secrets (the API key is never written to it), but it does contain the
# tenancy's OCID and each VM's public IP. Commit and push it after each run.
#
# ## One-time setup
#
# From the devshell, with your security key plugged in:
#
# 1. Create the API key that OpenTofu signs in with:
#
#   umask 077
#   openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out /tmp/oci-api-key.pem
#   agenix edit -i /tmp/oci-api-key.pem modules/meta/oracle-cloud/oci-api-key.age
#   openssl pkey -in /tmp/oci-api-key.pem -pubout -out modules/meta/oracle-cloud/oci-api-key.pub
#   rm /tmp/oci-api-key.pem
#
# 2. In Oracle Cloud's console, under your profile's "API keys", add
#    oci-api-key.pub.
#
# 3. In Pleasance, set `garden.oracle-cloud.{region,tenancy,user}`.
#
{
  garden,
  lib,
  rootPath,
  ...
}:
let
  relative = path: lib.removePrefix "${toString rootPath}/" (toString path);
in
{
  perSystem =
    { config, pkgs, ... }:
    {
      packages.provision-oracle-cloud = pkgs.writeShellApplication {
        name = "provision-oracle-cloud";
        runtimeInputs = [
          pkgs.age
          pkgs.jq
          pkgs.openssh
          pkgs.openssl
          (pkgs.opentofu.withPlugins (plugins: [ plugins.oracle_oci ]))
          config.packages.age-plugin-fido2prf-fixed
          config.packages.install-host
        ];
        runtimeEnv = {
          API_KEY = relative ./oci-api-key.age;
          HOST_NAMES = lib.concatMapStringsSep ", " (host: host.name) garden.oracle-cloud.hosts;
          MASTER_IDENTITY = garden.agenix.masterIdentity;
        };
        text = builtins.readFile ./provision-oracle-cloud.bash;
      };

      devshells.default.commands = [
        {
          package = config.packages.provision-oracle-cloud;
          help = "Provision VMs on Oracle Cloud, and install NixOS onto any new ones";
        }
      ];
    };
}
