{ aspectPath, lib, ... }:
let
  description = ''
    nh, a friendlier front end for switching and cleaning up, pointed at this
    flake's checkout.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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
