{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    os = { self', options, ... }: {
      config = {
        nixpkgs = {
          config.allowUnfree = true;
          overlays = [ (_: _: { local = self'.packages; }) ];
        };
      }
      # Only set when the home-manager module is imported (i.e. the host has a
      # homeManager user); otherwise the option doesn't exist so evaluation
      # would fail.
      // lib.optionalAttrs (options ? home-manager) {
        home-manager.useGlobalPkgs = lib.mkDefault true;
      };
    };
  };
}
