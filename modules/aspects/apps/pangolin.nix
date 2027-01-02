{ den, ... }:
{
  den.aspects.apps.pangolin = {
    description = ''
      Pangolin's macOS client, installed into `/Applications/Nix Apps` so macOS
      allows its PacketTunnel system extension.
    '';

    includes = [ den.aspects.services.pangolin.ssh ];

    darwin =
      { self', ... }:
      {
        # Installed at the system level so nix-darwin copies Pangolin.app into
        # `/Applications/Nix Apps` rather than symlinking it via Home Manager,
        # which macOS rejects for system extensions
        environment.systemPackages = [ self'.packages.pangolin-bin ];
      };
  };
}
