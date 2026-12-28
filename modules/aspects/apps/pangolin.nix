{
  den,
  garden,
  lib,
  ...
}:
{
  den.aspects.apps.pangolin = {
    description = ''
      Pangolin's macOS client, installed into `/Applications/Nix Apps` so macOS
      allows its PacketTunnel system extension.

      SSH reaches other hosts through Pangolin by their bare name (`ssh aloe`),
      when they run Newt (see `pangolin-resources`). SSH tries the host's alias
      (`aloe.internal`) first, which Pangolin resolves, and falls back to the
      bare name if the alias doesn't resolve.
    '';

    includes = [
      # Every host's key and name, from secrets.ssh-keys.hosts
      den.aspects.secrets.ssh-keys.fleet
    ];

    darwin =
      {
        self',
        ssh-host-keys,
        ...
      }:
      let
        hostKeys = garden.lib.ssh.sortHostKeys ssh-host-keys;
      in
      {
        # Installed at the system level so nix-darwin copies Pangolin.app into
        # `/Applications/Nix Apps` rather than symlinking it via Home Manager,
        # which macOS rejects for system extensions
        environment.systemPackages = [ self'.packages.pangolin-bin ];

        # `ssh aloe` looks for aloe.internal first (see
        # garden.lib.pangolin.hostAlias). Only for the fleet's bare names,
        # so other names never wait on an extra lookup.
        programs.ssh.extraConfig = ''
          Host ${lib.concatMapStringsSep " " (key: key.hostName) hostKeys}
            CanonicalizeHostname yes
            CanonicalDomains ${garden.lib.pangolin.hostDomain}
            CanonicalizeMaxDots 0
        '';

        # SSH checks the host's key under the name it ends up using
        programs.ssh.knownHosts = lib.listToAttrs (
          map (key: lib.nameValuePair key.name { hostNames = [ (garden.lib.pangolin.hostAlias key) ]; }) (
            garden.lib.ssh.generated hostKeys
          )
        );
      };
  };
}
