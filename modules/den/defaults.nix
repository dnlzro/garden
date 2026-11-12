{ lib, den, ... }: {
  den.default.includes = [
    den.batteries.hostname
    den.batteries.define-user
    den.batteries.home-symlinks
    den.batteries.inputs'
    den.batteries.self'
  ];

  den.schema.host.includes = [
    den.batteries.agenix-host
  ];

  den.schema.user.includes = [
    den.batteries.agenix-user
  ];

  den.default.darwin.system.stateVersion = lib.mkDefault 6;

  den.default.homeManager.home.stateVersion = lib.mkDefault "26.11";
}
