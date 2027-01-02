{ den, ... }:
let
  ardiaApp = self': "${self'.packages.ardia-bin}/Applications/Ardia.app";
in
{
  den.aspects.apps.browsers.ardia = {
    description = ''
      Ardia, a Chromium browser with a sidebar, uBlock Origin, and a CLI for
      agents, with its bookmarks, policies, and settings. It can be pinned to the
      Dock (see `macos.dock-apps`) and opened for web links (see
      `macos.file-handlers`).
    '';

    includes = [ den.aspects.apps.browsers.bookmarks ];

    homeManager = { browser-bookmarks, self', ... }: {
      imports = [
        ./_module.nix
        (import ./_bookmarks.nix browser-bookmarks)
        ./_policies.nix
        ./_settings.nix
      ];

      home.packages = [ self'.packages.ardia-bin ];
      programs.ardia.enable = true;
    };

    dock-apps = { self', ... }: [ (ardiaApp self') ];

    file-types =
      { self', ... }:
      {
        app = ardiaApp self';
        utis = [
          "public.html"
          "public.xhtml"
        ];
        schemes = [ "http" ];
      };
  };
}
