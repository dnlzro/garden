{
  den.aspects.core.zram = {
    description = ''
      In-RAM compressed swap (`lz4`, up to 100% of RAM, capped at 8 GiB), with
      virtual memory tuned for swap that lives in RAM. Don't combine with a
      disk swapfile.
    '';

    nixos = {
      # Use `lz4` over `zstd` to keep swap latency low
      zramSwap = {
        enable = true;
        algorithm = "lz4";
        memoryPercent = 100;
        memoryMax = 8 * 1024 * 1024 * 1024;
      };

      boot.kernel.sysctl = {
        # Tune virtual memory for RAM-backed zram: read one page at a time,
        # favour swapping anonymous pages over dropping file cache, and start
        # background reclaim earlier without boost spikes.
        "vm.page-cluster" = 0;
        "vm.swappiness" = 180;
        "vm.watermark_boost_factor" = 0;
        "vm.watermark_scale_factor" = 125;
      };
    };
  };
}
