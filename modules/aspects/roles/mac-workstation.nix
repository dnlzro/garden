{ den, ... }:
{
  den.aspects.roles.mac-workstation = {
    description = ''
      A Mac that someone sits at. It sets up macOS (defaults, Touch ID for
      `sudo`, Home Manager apps linked into `~/Applications`, and so on), and
      deploys itself only overnight, so it never switches while in use.

      Most of these aspects are Home Manager config, so they reach a user only
      if the user includes `den.batteries.host-aspects`.
    '';

    includes = with den.aspects; [
      core.comin.nightly
      macos.bennie
      macos.defaults._ # Every area
      macos.hushlogin
      macos.launchd-env
      macos.link-apps
      macos.pared
      macos.startup-chime
      macos.touchid-auth
    ];
  };
}
