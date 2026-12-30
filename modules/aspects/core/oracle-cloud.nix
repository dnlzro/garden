{
  garden,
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

  den.aspects.core.oracle-cloud = {
    inherit description;

    # The defaults are the smallest Ampere A1 VM that nixos-anywhere can install
    # onto (its kexec installer needs at least 1.5 GB of RAM).
    #
    # NOTE: Oracle gives each paid tenancy 3,000 OCPU hours and 18,000 GB hours
    # of Ampere A1 a month for free, which is 4 OCPUs and 24 GB of RAM running
    # all month (see https://www.oracle.com/ca-en/cloud/price-list/). The first
    # 200 GB of block and boot volumes are also free.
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

          It only applies when the VM is created; OpenTofu ignores later
          changes.
        '';
      };
    };

    includes = [
      (
        { host, ... }:
        {
          name = "core/oracle-cloud/${host.name}";
          nixos.assertions =
            let
              inherit (host.settings.core.oracle-cloud) ocpus memoryGBs;
            in
            [
              {
                assertion = memoryGBs >= ocpus && memoryGBs <= 64 * ocpus;
                message = "oracle-cloud: host ${host.name} has memoryGBs = ${toString memoryGBs}, but Oracle allows 1 to 64 GB per OCPU, and it has ocpus = ${toString ocpus}.";
              }
            ];
        }
      )
    ];

    nixos =
      { modulesPath, ... }:
      {
        imports = [
          "${modulesPath}/profiles/qemu-guest.nix"
        ]
        ++ [ (garden.lib.requireInput "disko" "core.oracle-cloud").nixosModules.disko ];

        # The firmware's boot entries don't stick, so boot from the fallback
        # path (EFI/BOOT/BOOTAA64.EFI), which systemd-boot also installs to
        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = false;
        # /boot fits five kernels with their initrds. NixOS applies this limit to
        # each profile: `system`, comin's, and core.auto-reboot's, which only
        # ever has one generation.
        boot.loader.systemd-boot.configurationLimit = 2;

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
