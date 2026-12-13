# Installs a NixOS host from this flake onto a machine over SSH using
# nixos-anywhere (https://github.com/nix-community/nixos-anywhere). This wipes
# the machine's disks using the host's disko layout. From the devshell, with
# your security key plugged in:
#
#   install-host <host> root@<address>
#
# The machine may be booted from sapling (see modules/hosts/sapling), or be
# running any Linux that nixos-anywhere can kexec from (e.g., a cloud VM's stock
# image).
#
# It decrypts the host's agenix identity (see secrets.agenix), then has
# nixos-anywhere copy it onto the new disk before installing. The configuration
# is evaluated and built here, where pleasance can be fetched, so the host
# doesn't need the bootstrap (see ../bootstrap). Extra arguments go to
# nixos-anywhere.
#
# Before building, nixos-anywhere writes the machine's hardware report to
# modules/hosts/<host>/facter.json (see core.facter), replacing any old one. To
# only write the report, without wiping anything (e.g., to find the disk's ID
# for disko), stop after booting the installer:
#
#   install-host <host> root@<address> --phases kexec
#
# NOTE: Once it's installed, the host follows main (see core.comin), so be sure
# to push it, its hardware report, its keys, and its rekeyed secrets.
{
  garden,
  lib,
  rootPath,
  ...
}:
{
  perSystem =
    { config, pkgs, ... }:
    let
      hosts = lib.filter (host: host.class == "nixos") garden.hosts;

      # Relative to the flake's root, and resolved at runtime, so a freshly
      # generated identity works without reloading the devshell
      relative = path: lib.removePrefix "${toString rootPath}/" (toString path);

      # Sets `secret`, `pub`, and `facter` for a host
      selectHost = ''
        selectHost() {
          case "$1" in
            ${lib.concatMapStrings (host: ''
              ${lib.escapeShellArg host.name})
                secret="$flake_root/"${lib.escapeShellArg (relative host.keys.age.secret)}
                pub="$flake_root/"${lib.escapeShellArg (relative host.keys.age.pub)}
                facter="$flake_root/"${lib.escapeShellArg (relative host.facterReport)}
                ;;
            '') hosts}
            *) die "can't install '$1'; pass one of: $HOST_NAMES" ;;
          esac
        }
      '';
    in
    {
      packages.install-host = pkgs.writeShellApplication {
        name = "install-host";
        runtimeInputs = [
          pkgs.age
          pkgs.nixos-anywhere
          config.packages.age-plugin-fido2prf-fixed
        ];
        runtimeEnv = {
          HOST_NAMES = lib.concatMapStringsSep ", " (host: host.name) hosts;
          IDENTITY_PATH = garden.agenix.identityPath;
          MASTER_IDENTITY = garden.agenix.masterIdentity;
        };
        text = selectHost + builtins.readFile ./install-host.bash;
      };

      devshells.default.commands = [
        {
          package = config.packages.install-host;
          help = "Install a NixOS host over SSH, with nixos-anywhere";
        }
      ];
    };
}
