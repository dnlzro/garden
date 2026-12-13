{ aspectPath, lib, ... }:
let
  description = ''
    A Matrix to iMessage bridge. See: https://corten-matrix.com.

    See also: The README.md next to this file for full setup steps and fixes
    for common problems.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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
