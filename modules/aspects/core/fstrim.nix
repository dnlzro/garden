{
  den.aspects.core.fstrim = {
    description = ''
      Skips NixOS's weekly SSD TRIM while a laptop is running on battery.
    '';

    nixos.systemd.services.fstrim.unitConfig.ConditionACPower = true;
  };
}
