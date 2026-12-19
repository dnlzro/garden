{
  den.aspects.fonts.nerd-symbols = {
    description = ''
      Nerd Font symbols, as an icon-only font that apps fall back to, so no
      other font needs patching.
    '';

    homeManager = { pkgs, ... }: {
      # An icon-only font that apps fall back to for Nerd Font symbols, so no
      # other font needs patching
      home.packages = [ pkgs.nerd-fonts.symbols-only ];
    };
  };
}
