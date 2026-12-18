{ den, ... }:
{
  den.hosts.aarch64-linux.dew.settings.core.comin.url = "https://github.com/dnlzro/garden.git";

  den.aspects.dew = {
    includes = with den.aspects; [
      roles.base
      core.comin
      core.oracle-cloud
      core.sshd
      apps.dix
      services.pangolin
      services.pocket-id
    ];

    nixos = {
      # comin evaluates and builds this flake on the host, which needs more than
      # 2 GB of memory
      zramSwap.enable = true;
      swapDevices = [
        {
          device = "/var/lib/swapfile";
          size = 4 * 1024;
        }
      ];
    };
  };
}
