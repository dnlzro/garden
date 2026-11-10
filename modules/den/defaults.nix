{ lib, den, ... }: {
  den.default.includes = [
    den.batteries.hostname
    den.batteries.inputs'
    den.batteries.self'
  ];

  den.default.darwin.system.stateVersion = lib.mkDefault 6;

  den.default.homeManager.home.stateVersion = lib.mkDefault "26.11";
}
