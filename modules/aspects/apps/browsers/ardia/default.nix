let
  ardiaApp = self': "${self'.packages.ardia-bin}/Applications/Ardia.app";
in
{
  den.aspects.apps.browsers.ardia = {
    homeManager = { self', ... }: {
      imports = [
        ./_module.nix
        ./_bookmarks.nix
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
