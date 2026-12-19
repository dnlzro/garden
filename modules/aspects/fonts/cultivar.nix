{
  den.aspects.fonts.cultivar = {
    description = ''
      Cultivar, a typeface made for developers.
    '';

    homeManager = { self', ... }: { home.packages = [ self'.packages.cultivar ]; };
  };
}
