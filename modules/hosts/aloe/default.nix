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
      roles.default
      core.sshd
      core.mdns
      (den.batteries.root-access [ "daniel" ])
    ];

    nixos = {
      imports = lib.optional (inputs ? disko) inputs.disko.nixosModules.disko;

      # Hardware detection; generated with nixos-facter
      hardware.facter.reportPath = lib.mkIf (builtins.pathExists ./facter.json) ./facter.json;

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      disko.devices.disk.main = {
        type = "disk";
        device = "/dev/disk/by-id/nvme-CHANGE-ME";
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
