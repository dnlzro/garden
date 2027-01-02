{ den, ... }:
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

      # NixOS runs `systemd-oomd` with nothing to watch by default. Scoping it
      # to `app.slice` spares the compositor in `session.slice`.
      systemd.user.slices.app.sliceConfig = {
        ManagedOOMMemoryPressure = "kill";
        ManagedOOMSwap = "kill";
      };
    };
  };
}
