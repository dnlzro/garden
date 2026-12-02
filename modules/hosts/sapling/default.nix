# Headless NixOS installer ISO with SSH access (key-only) and mDNS, so it can
# be reached upon boot via `ssh root@sapling.local`. To build the ISO, run:
#
#   nix build .#nixosConfigurations.sapling.config.system.build.isoImage
#
# Then boot a machine from it, and install a host onto it with `install-host`
# (see modules/meta/install-host).
#
# NOTE: This is configured outside of Den on purpose, since it's a throwaway
# installer image, not a host.
{
  garden,
  inputs,
  lib,
  ...
}:
let
  sshKeys = lib.pipe garden.users [
    (map (user: user.keys.ssh.pub))
    lib.unique
    (lib.filter builtins.pathExists)
  ];
in
{
  flake.nixosConfigurations.sapling = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
      {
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
        # Hosts are installed from this flake (with `install-host`), which
        # brings its own nixpkgs; a bundled copy only bloats the ISO
        system.installer.channel.enable = false;
        # Faster to build (especially under emulation), but slightly bigger ISO
        isoImage.squashfsCompression = "zstd -Xcompression-level 6";
      }
    ];
  };
}
