{ den, ... }:
{
  den.hosts.aarch64-darwin.rose = {
    users.daniel = {
      classes = [ "homeManager" ];
      uid = 502;
    };
  };

  den.aspects.rose = {
    includes = with den.aspects; [
      roles.default
      core.nixbuild
      macos.auto-upgrade
    ];
  };
}
