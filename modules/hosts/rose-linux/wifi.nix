# Works around Wi-Fi dropping shortly after it connects
{
  den.aspects.rose-linux.nixos = {
    # With the Wi-Fi chip's own roaming on, it often stops hearing the router
    # 10 to 20 seconds after joining 5 GHz, then can't rejoin for a while.
    # Turning it off seems to make this rarer, but doesn't fix it. It also
    # makes the driver wait 4 seconds instead of 2 before giving up. No
    # upstream fix is known, so retest without it after kernel updates.
    # (https://github.com/aurora-silicon/linux/issues/9266)
    boot.extraModprobeConfig = "options brcmfmac roamoff=1";
  };
}
