{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = { pkgs, ... }: {
      # Icon-only font, used as a fallback (this avoids patching specific fonts
      # to support Nerd symbols)
      home.packages = [ pkgs.nerd-fonts.symbols-only ];
    };
  };
}
