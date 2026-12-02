{ aspectPath, lib, ... }:
let
  description = ''
    bennie, which sets a solid-colour wallpaper that follows light and dark mode.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeDarwin =
      {
        config,
        self',
        ...
      }:
      let
        package = self'.packages.bennie-bin;
      in
      {
        home.packages = [ package ];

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
