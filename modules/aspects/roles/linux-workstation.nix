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
      core.fstrim
      core.login-screen
      core.oomd
      core.window-buttons
      core.zram
    ];
  };
}
