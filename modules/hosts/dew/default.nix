{ den, ... }:
{
  den.hosts.aarch64-linux.dew.settings.core = {
    comin.url = "https://github.com/dnlzro/garden.git";
    auto-reboot.time = "04:00 America/Toronto";
  };

  den.aspects.dew = {
    description = "Oracle Cloud server (Pangolin, Pocket ID).";

    includes = with den.aspects; [
      roles.base
      roles.server
      core.oracle-cloud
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
