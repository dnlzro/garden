{ den, ... }:
{
  den.aspects.roles.linux-workstation = {
    description = ''
      A NixOS machine that someone sits at, with the Sway window manager,
      the Vicinae launcher, ReGreet as its login greeter, and compressed zram
      swap.

      Home Manager config in its aspects reaches a user only if the user
      includes `den.batteries.host-aspects`.
    '';

    includes = with den.aspects; [
      apps.sway
      apps.vicinae
      core.dark-mode
      core.regreet
      core.zram
    ];
  };
}
