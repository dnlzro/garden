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
    description = "MacBook Air M1 (nix-darwin).";

    includes = with den.aspects; [
      roles.base
      roles.mac-workstation
      core.nixbuild
      apps.ghostty
      apps.pangolin
    ];
  };
}
