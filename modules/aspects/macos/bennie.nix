{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      {
        pkgs,
        config,
        ...
      }:
      let
        package = pkgs.local.bennie;
      in
      {
        home.packages = [ package ];

        # TOOD: Make this configurable per-user
        xdg.configFile."bennie/config.json".text = builtins.toJSON {
          light = "#F9F9F9";
          dark = "#191919";
        };

        home.activation.bennie = config.lib.dag.entryAfter [ "writeBoundary" ] ''
          run ${package}/bin/bennie || verboseEcho "bennie: wallpaper not applied (no GUI session?)"
        '';
      };
  };
}
