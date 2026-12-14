{
  aspectPath,
  inputs,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;

  description = ''
    Configure a NixOS host for its Oracle Cloud VM. `provision-oracle-cloud`
    creates a VM for every host that includes this aspect.
  '';
in
{
  flake-file.inputs.disko.url = "github:nix-community/disko";

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    # The defaults are the smallest Ampere A1 VM that nixos-anywhere can install
    # onto (its kexec installer needs at least 1.5 GB of RAM).
    #
    # NOTE: "Each paid tenancy gets the first 3,000 OCPU hours and 18,000 GB
    # hours per month for free to create Ampere A1 Compute instances" (see
    # https://www.oracle.com/ca-en/cloud/price-list/). This translates to:
    #
    # - 4 OCPUs
    # - 24 GB of RAM
    # - 200 GB of storage
    #
    settings = {
      ocpus = mkOption {
        type = types.ints.positive;
        default = 1;
        description = "Number of OCPUs (Ampere cores).";
      };
      memoryGBs = mkOption {
        type = types.ints.positive;
        default = 2;
        description = "Memory in GB, between 1 and 64 per OCPU.";
      };
      bootVolumeGBs = mkOption {
        type = types.nullOr types.ints.positive;
        default = null;
        description = ''
          Size of the boot volume in GB. If set, it must be at least 50. By
          default, it's the size of Ubuntu's image (about 47 GB).

          NOTE: Only applies when the VM is created; it cannot be changed.
        '';
      };
    };

    nixos =
      { modulesPath, ... }:
      {
        imports = [
          "${modulesPath}/profiles/qemu-guest.nix"
        ]
        ++ lib.optional (inputs ? disko) inputs.disko.nixosModules.disko;

        # The firmware's boot entries don't stick, so boot from the fallback
        # path (EFI/BOOT/BOOTAA64.EFI), which systemd-boot also installs to
        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = false;

        # Shows up in the console's "Console connection", which is the way in
        # if SSH ever breaks
        boot.kernelParams = [ "console=ttyAMA0" ];

        disko.devices.disk.main = {
          type = "disk";
          # VMs only have one (boot) disk, so the name is stable
          device = "/dev/sda";
          content = {
            type = "gpt";
            partitions = {
              ESP = {
                size = "512M";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  mountOptions = [ "umask=0077" ];
                };
              };
              root = {
                size = "100%";
                content = {
                  type = "filesystem";
                  format = "ext4";
                  mountpoint = "/";
                };
              };
            };
          };
        };
      };
  };
}
