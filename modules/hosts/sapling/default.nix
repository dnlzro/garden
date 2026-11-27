# Headless NixOS installer ISO with SSH access (key-only) and mDNS, so it can
# be reached upon boot via `shh root@sapling.local`. To build the ISO, run:
#
#   nix build .#nixosConfigurations.sapling.config.system.build.isoImage
#
# NOTE: This is configured outside of Den on purpose, since it's a throwaway
# boot medium, not a true host.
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
        # Hosts are installed from this flake (with `nixos-install --flake`),
        # which brings its own nixpkgs; a bundled copy only slows down
        # evaluation and bloats the ISO
        system.installer.channel.enable = false;
        # Faster to build (especially under emulation), but slightly bigger ISO
        isoImage.squashfsCompression = "zstd -Xcompression-level 6";
      }
    ];
  };
}
