# Headless NixOS installer ISO, reachable once it boots with
# `ssh root@sapling.local` (keys only). Build it with:
#
#   nix build .#nixosConfigurations.sapling.config.system.build.isoImage
#
# Then boot a machine from it, and install a host onto it with `install-host`
# (see modules/meta/install-host).
#
# It's built up from nixpkgs' ISO module, not the stock minimal installer, which
# adds rescue tools, manuals, git, NetworkManager, and ~800 MB of firmware.
# nixos-anywhere copies everything a host needs anyway. See
# https://natkr.com/2026-06-19-nixos-but-smol.
#
# NOTE: This is configured outside Den on purpose: it's a throwaway installer
# image, not a host.
{
  garden,
  inputs,
  lib,
  ...
}:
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
            # Builds faster than the default, level 19, but the ISO is a bit
            # bigger
            squashfsCompression = "zstd -Xcompression-level 6";
          };

          boot.loader.timeout = lib.mkForce 1;

          hardware.enableAllHardware = true;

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

          environment.systemPackages = [
            pkgs.nixos-facter
            # For rescuing a host with an encrypted disk, once there is one
            pkgs.cryptsetup
          ];

          boot.supportedFilesystems.btrfs = true;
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
          users.users.root.openssh.authorizedKeys.keyFiles = garden.lib.ssh.userKeys;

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
