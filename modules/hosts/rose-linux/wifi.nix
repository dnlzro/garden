# Works around Wi-Fi dropping shortly after it connects
{
  den.aspects.rose-linux.nixos =
    { config, pkgs, ... }:
    let
      inherit (config.boot.kernelPackages) kernel;
    in
    {
      # With the Wi-Fi chip's own roaming on, it often stops hearing the router
      # 10 to 20 seconds after joining 5 GHz, then can't rejoin for a while.
      # Turning it off seems to make this rarer, but doesn't fix it. It also
      # makes the driver wait 4 seconds instead of 2 before giving up. No
      # upstream fix is known, so retest without it after kernel updates.
      boot.extraModprobeConfig = "options brcmfmac roamoff=1";

      # Aurora's 7.4 kernel can lose the connection when Wi-Fi power saving is on
      # (https://github.com/aurora-silicon/linux/issues/9042)
      networking.networkmanager.wifi.powersave = false;

      # Stops the build once the kernel has the power saving fix. This looks in
      # the driver for a function that the fix adds, since kernels with and
      # without it can have the same version. It's not in `assertions`, because
      # reading the driver there would mean downloading the kernel just to
      # evaluate.
      system.checks = [
        (pkgs.runCommand "check-wifi-powersave-workaround" { } ''
          driver=${kernel.modules}/lib/modules/${kernel.modDirVersion}/kernel/drivers/net/wireless/broadcom/brcm80211/brcmfmac/brcmfmac.ko
          if [ ! -f "$driver" ]; then
            echo "Can't find the Wi-Fi driver at $driver. Update its path in modules/hosts/rose-linux/wifi.nix." >&2
            exit 1
          fi
          if grep -qaF brcmf_ps_nap_tx_kick "$driver"; then
            echo "Linux ${kernel.modDirVersion} has the fix for https://github.com/aurora-silicon/linux/issues/9042. Remove the powersave setting and this check from modules/hosts/rose-linux/wifi.nix to turn Wi-Fi power saving back on." >&2
            exit 1
          fi
          touch $out
        '')
      ];
    };
}
