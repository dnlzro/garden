{ den, ... }:
{
  den.hosts.aarch64-darwin.rose = {
    users.daniel = {
      classes = [ "homeManager" ];
      uid = 502;
    };
  };

  den.aspects.rose = {
    includes =
      with den.aspects;
      [
        roles.default
        core.comin.nightly
        core.nixbuild
      ]
      # macOS-only aspects. Their homeManager configs reach this host's users
      # through `den.batteries.host-aspects` (see the users' aspects).
      ++ [
        (macos.file-handlers [
          apps.gram
          apps.browsers.zen
          apps.iina
        ])
        (macos.dock-apps [
          apps.browsers.zen
          apps.gram
        ])
        apps.aerospace
        apps.ai.parakeet-mlx
        apps.ai.t3code
        apps.iina
        apps.mole
        apps.vicinae
        macos.bennie
        macos.defaults.appearance
        macos.defaults.dock
        macos.defaults.finder
        macos.defaults.keyboard
        macos.defaults.locale
        macos.defaults.menubar
        macos.defaults.privacy
        macos.defaults.screenshots
        macos.defaults.trackpad
        macos.defaults.windows
        macos.gitignore
        macos.hushlogin
        macos.link-apps
        macos.pared
        macos.touchid-auth
      ];
  };
}
