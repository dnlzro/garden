{
  den,
  garden,
  ...
}:
{
  flake-file.inputs.disko.url = "github:nix-community/disko";

  den.hosts.x86_64-linux.aloe.settings.core = {
    comin.url = "https://github.com/dnlzro/garden.git";
    # An hour after Dew, which it's reached through
    auto-reboot.time = "05:00 America/Toronto";
  };

  den.aspects.aloe = {
    description = "Home server.";

    includes = with den.aspects; [
      roles.base
      roles.server
      core.mdns
      core.zram
      services.bookorbit
      services.newt
      services.corten-matrix
      services.dawarich
      services.readeck
    ];

    nixos = {
      imports = [ (garden.lib.requireInput "disko" "aloe").nixosModules.disko ];

      services.corten-matrix.beeper.enable = true;

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      disko.devices.disk.main = {
        type = "disk";
        device = "/dev/disk/by-id/nvme-256GB_SSD_CN052BH0301874";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "1G";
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
