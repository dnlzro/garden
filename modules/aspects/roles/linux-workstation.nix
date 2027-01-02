{ den, ... }:
let
  sessionMemory = {
    MemoryMin = "256M";
    MemoryLow = "512M";
  };
in
{
  den.aspects.roles.linux-workstation = {
    description = ''
      A NixOS machine that someone sits at, with the Niri window manager,
      the Vicinae launcher, a login screen made with Quickshell, no window buttons,
      compressed zram swap, and `systemd-oomd` watching user apps.

      Home Manager config in its aspects reaches a user only if the user
      includes `den.batteries.host-aspects`.
    '';

    includes = with den.aspects; [
      apps.niri
      apps.vicinae
      core.dark-mode
      core.login-screen
      core.window-buttons
      core.zram
    ];

    nixos = {
      # Run nixpkgs Electron apps (like Obsidian) natively on Wayland
      environment.sessionVariables.NIXOS_OZONE_WL = "1";

      # Skip weekly SSD TRIM while running on battery
      systemd.services.fstrim.unitConfig.ConditionACPower = true;

      # Propagate memory protection down to `session.slice` so the compositor,
      # bar, and audio aren't reclaimed under memory pressure
      systemd.slices.user.sliceConfig = sessionMemory;
      systemd.slices."user-".sliceConfig = sessionMemory;
      systemd.services."user@".serviceConfig = sessionMemory;

      systemd.user.slices = {
        # NixOS runs `systemd-oomd` with nothing to watch by default. Scoping it
        # to `app.slice` spares the compositor in `session.slice`.
        app.sliceConfig = {
          ManagedOOMMemoryPressure = "kill";
          ManagedOOMSwap = "kill";
        };
        session.sliceConfig = sessionMemory // {
          ManagedOOMMemoryPressure = "auto";
          ManagedOOMSwap = "auto";
        };
      };
    };
  };
}
