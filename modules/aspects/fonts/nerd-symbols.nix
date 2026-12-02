{ aspectPath, lib, ... }:
let
  description = ''
    Nerd Font symbols on their own, as a fallback font for icons.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = { pkgs, ... }: {
      # Icon-only font, used as a fallback (this avoids patching specific fonts
      # to support Nerd symbols)
      home.packages = [ pkgs.nerd-fonts.symbols-only ];
    };
  };
}
