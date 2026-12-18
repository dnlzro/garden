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
