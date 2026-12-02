{ aspectPath, lib, ... }:
let
  description = ''
    The GitHub CLI.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = {
      programs.gh = {
        enable = true;
      };
    };
  };
}
