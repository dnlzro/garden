# Headless NixOS installer ISO with SSH access (key-only) and mDNS, so it can
# be reached as root@sapling.local. To build, run:
#
#   nix build .#nixosConfigurations.sapling.config.system.build.isoImage
#
# NOTE: This is configured outside of Den on purpose, since it's a throwaway
# boot medium, not a true host.
{
  inputs,
  lib,
  rootPath,
  ...
}:
let
  batteries = import ../../den/batteries/_lib.nix { inherit lib rootPath; };

  # Every user's public SSH key
  #
  # TODO: Should every host be able to login? Perhaps roles are needed...
  sshKeys = lib.pipe (builtins.readDir batteries.usersDir) [
    (lib.filterAttrs (name: type: type == "directory"))
    lib.attrNames
    (map (name: (batteries.userKeys name).ssh.pub))
    (lib.filter builtins.pathExists)
  ];
in
{
  flake.nixosConfigurations.sapling = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
      {
        # TODO: Can we make it generic, and provide the target platform as an
        # argument to the build command?
        nixpkgs.hostPlatform = "x86_64-linux";
        networking.hostName = "sapling";
        users.users.root.openssh.authorizedKeys.keyFiles = sshKeys;
        services.avahi = {
          enable = true;
          nssmdns4 = true;
          settings.publish = {
            disable-publishing = false;
            publish-addresses = true;
          };
        };
        # Faster to build (especially under emulation), but slightly bigger ISO
        isoImage.squashfsCompression = "zstd -Xcompression-level 6";
      }
    ];
  };
}
