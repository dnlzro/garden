{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    description = ''
      Sets your wallpaper to a solid colour that follows light and dark mode,
      using bennie. It's applied when you switch, and only if you're signed in
      to the desktop; otherwise it waits for the next switch.
    '';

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
