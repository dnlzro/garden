# Headless NixOS installer ISO with SSH access (key-only) and mDNS, so it can
# be reached upon boot via `ssh root@sapling.local`. To build the ISO, run:
#
#   nix build .#nixosConfigurations.sapling.config.system.build.isoImage
#
# Then boot a machine from it, and install a host onto it with `install-host`
# (see modules/meta/install-host).
#
# It's kept small (see https://natkr.com/2026-06-19-nixos-but-smol), since
# nixos-anywhere copies everything a host needs onto it anyway. So rather than
# the stock minimal installer (with its rescue tools, manuals, git,
# NetworkManager, and ~800 MB of firmware), it's built up from the ISO module
# itself.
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
      "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/iso-image.nix"
      "${inputs.nixpkgs}/nixos/modules/profiles/minimal.nix"
      (
        { pkgs, ... }:
        {
          nixpkgs.hostPlatform = "x86_64-linux";
          system.stateVersion = lib.trivial.release;
          networking.hostName = "sapling";

          # nixos-anywhere only skips kexec'ing into its own installer when it
          # sees this
          system.nixos.variant_id = "installer";

          isoImage = {
            makeEfiBootable = true;
            # Hosts boot with UEFI anyway
            makeBiosBootable = false;
            # Faster to build, but slightly bigger ISO
            squashfsCompression = "zstd -Xcompression-level 6";
          };

          boot.loader.timeout = lib.mkForce 1;

          # Drivers for booting off most disks and controllers
          hardware.enableAllHardware = true;

          # Only include firmware for wired network cards
          hardware.enableRedistributableFirmware = lib.mkForce false;
          hardware.firmware = [
            (pkgs.runCommand "linux-firmware-ethernet" { } ''
              mkdir -p $out/lib/firmware
              cd ${pkgs.linux-firmware}/lib/firmware
              cp -r --parents rtl_nic intel/ice bnx2 bnx2x tigon $out/lib/firmware
            '')
          ];

          # Hosts are installed from this flake, which brings its own nixpkgs
          nixpkgs.flake = {
            setFlakeRegistry = false;
            setNixPath = false;
          };

          # Only kept around to install GRUB offline
          system.extraDependencies = lib.mkForce [ ];

          # nixos-anywhere only runs nixos-install
          system.tools = {
            nixos-build-vms.enable = false;
            nixos-generate-config.enable = false;
            nixos-option.enable = false;
            nixos-rebuild.enable = false;
          };

          environment.systemPackages = [ pkgs.nixos-facter ];

          boot.supportedFilesystems.zfs = true;
          networking.hostId = "8425e349";

          services.avahi = {
            enable = true;
            nssmdns4 = true;
            settings.publish = {
              disable-publishing = false;
              publish-addresses = true;
            };
          };

          services.openssh.enable = true;
          users.users.root.openssh.authorizedKeys.keyFiles = sshKeys;

          # Lets you poke around from the console if it doesn't come online
          services.getty.autologinUser = "root";

          # As in the stock installer; makes Nix less likely to fail to fork
          # without swap
          boot.kernel.sysctl."vm.overcommit_memory" = "1";
        }
      )
    ];
  };
}
