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
    den.batteries.ssh-keys-host
  ];

  den.schema.user.includes = [
    den.batteries.agenix-user
    den.batteries.ssh-keys-user
  ];

  den.default.darwin.system.stateVersion = lib.mkDefault 6;

  den.default.nixos.system.stateVersion = lib.mkDefault "26.11";

  den.default.homeManager =
    { config, ... }:
    {
      home.stateVersion = lib.mkDefault "26.11";

      home.flakeDirectory = lib.mkDefault "${config.home.homeDirectory}/garden";
      home.privateDirectory = lib.mkDefault "${config.home.homeDirectory}/pleasance/cloister";
    };
}
