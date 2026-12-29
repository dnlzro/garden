{ den, ... }:
{
  den.aspects.roles.linux-workstation = {
    description = ''
      A NixOS machine that someone sits at, with the Sway window manager,
      macOS-style Cmd shortcuts, the Vicinae launcher, and ReGreet as its login
      greeter.

      Home Manager config in its aspects reaches a user only if the user
      includes `den.batteries.host-aspects`.
    '';

    includes = with den.aspects; [
      apps.sway
      apps.vicinae
      core.dark-mode
      core.mac-keys
      core.regreet
    ];
  };
}
