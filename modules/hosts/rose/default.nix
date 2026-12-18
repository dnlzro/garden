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
        roles.mac-workstation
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
        services.pangolin-cli
      ];
  };
}
