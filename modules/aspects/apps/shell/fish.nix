{ aspectPath, lib, ... }:
let
  description = ''
    The fish shell, without its greeting.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = {
      programs.fish = {
        enable = true;
        interactiveShellInit = ''
          set -g fish_greeting
        '';
      };
    };
  };
}
