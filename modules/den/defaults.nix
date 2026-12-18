{
  lib,
  den,
  ...
}:
{
  den.default.includes = [
    den.aspects.core.checkouts
    den.aspects.core.define-user
    den.aspects.core.home-symlinks
    den.aspects.core.xdg
    den.aspects.macos.launchd-env
    den.batteries.inputs'
    den.batteries.self'
  ];

  den.schema.host.includes = [
    den.aspects.secrets.agenix.hosts
    den.aspects.secrets.ssh-keys.hosts
    den.aspects.core.pleasance-key
    den.aspects.core.hostname
  ];

  den.schema.user.includes = [
    den.aspects.secrets.agenix.users
    den.aspects.secrets.ssh-keys.users
  ];

  den.default.darwin.system.stateVersion = lib.mkDefault 6;

  den.default.nixos.system.stateVersion = lib.mkDefault "26.11";

  den.default.homeManager.home.stateVersion = lib.mkDefault "26.11";
}
