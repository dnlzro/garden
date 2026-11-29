{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, ... }:
      {
        programs.nh = {
          enable = true;
          # Lets `nh darwin switch` run without a path. Shares the checkout
          # location from `home.flakeDirectory` (see modules/den/defaults.nix).
          flake = config.home.flakeDirectory;
        };
      };
  };
}
