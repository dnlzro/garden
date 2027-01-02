{ den, ... }:
{
  den.hosts.aarch64-linux.rose-linux.users.daniel = { };

  den.aspects.rose-linux = {
    description = ''
      NixOS on rose (MacBook Air M1), alongside macOS, with Aurora Silicon's
      hardware support (https://aurorasilicon.org).
    '';

    includes = with den.aspects; [
      roles.base
      roles.linux-workstation
      core.sshd
      core.mdns
      services.pangolin-cli
      core.mac-trackpad
      den.batteries.primary-user
    ];

    nixos = {
      # Not `services.automatic-timezoned`: on a phone hotspot, it goes by the
      # carrier's IP address, which can be in another province
      time.timeZone = "America/Toronto";

      # Aurora adds a CPU power budget to the Power Saver profile. Switch
      # profiles with `powerprofilesctl`.
      services.power-profiles-daemon.enable = true;

      # UPower defaults to HybridSleep, which needs hibernation support and a
      # disk swap area. Aurora's kernel leaves hibernation out and this host
      # only uses in-RAM zram swap, so make the clean shutdown fallback
      # explicit.
      services.upower.criticalPowerAction = "PowerOff";

      # Aurora configures GameMode to pin games to P-cores while keeping
      # `schedutil`, but only turns it on for KDE and GNOME.
      programs.gamemode.enable = true;

      system.stateVersion = "26.05";
    };
  };
}
