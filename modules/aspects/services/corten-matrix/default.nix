{ lib, ... }:
let
  description = ''
    Corten-Matrix (https://corten-matrix.com), a Matrix to iMessage bridge.
    The README.md beside this aspect has the setup steps and fixes for common
    problems.
  '';
in
{
  den.aspects.services.corten-matrix = {
    inherit description;

    persist = "/var/lib/corten-matrix";

    nixos =
      { config, self', ... }:
      {
        imports = [ ./_module.nix ];

        services.corten-matrix = {
          enable = lib.mkDefault true;
          package = lib.mkDefault self'.packages.corten-matrix-bin;
          carddav.file = config.age.secrets.corten-matrix-carddav.path;
          settings.network.ios_features = lib.mkDefault true;
        };

        age.secrets.corten-matrix-carddav.rekeyFile = ./carddav.age;
      };
  };
}
