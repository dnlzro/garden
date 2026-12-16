{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = { pkgs, ... }: {
      # An icon-only font that apps fall back to for Nerd Font symbols, so no
      # other font needs patching
      home.packages = [ pkgs.nerd-fonts.symbols-only ];
    };
  };
}
