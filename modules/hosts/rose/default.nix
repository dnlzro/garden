{ den, ... }:
{
  den.hosts.aarch64-darwin.rose = {
    users.daniel = {
      classes = [ "homeManager" ];
      uid = 502;
    };
    settings.core.comin.url = "https://github.com/dnlzro/garden.git";
  };

  den.aspects.rose = {
    includes =
      with den.aspects;
      [
        roles.base
        core.comin.nightly
        core.nixbuild
      ]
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
        apps.browsers.ardia
        apps.iina
        apps.mole
        apps.sonora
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
        macos.hushlogin
        macos.link-apps
        macos.pared
        macos.touchid-auth
        services.pangolin-cli
      ];
  };
}
