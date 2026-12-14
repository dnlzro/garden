{
  den,
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs.disko.url = "github:nix-community/disko";

  den.hosts.x86_64-linux.aloe = { };

  den.aspects.aloe = {
    includes = with den.aspects; [
      roles.base
      core.comin
      core.sshd
      core.mdns
      services.bookorbit
      services.caddy
      services.corten-matrix
      services.pocket-id
    ];

    nixos = {
      imports = lib.optional (inputs ? disko) inputs.disko.nixosModules.disko;

      services.corten-matrix.beeper.enable = true;

      # Sign in to BookOrbit only through OIDC
      services.bookorbit.environment.DISABLE_LOCAL_AUTH = "true";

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
