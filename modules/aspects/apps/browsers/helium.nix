{ aspectPath, lib, ... }:
let
  description = ''
    The Helium browser. It can be pinned to the dock, and made the default for web
    pages and links (see macos.dock-apps and macos.file-handlers).
  '';
in
{
  flake-file.inputs.helium.url = "github:schembriaiden/helium-browser-nix-flake";

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = { inputs', ... }: { home.packages = [ inputs'.helium.packages.default ]; };

    dock-apps = { inputs', ... }: [ "${inputs'.helium.packages.default}/Applications/Helium.app" ];

    file-types = { inputs', ... }: {
      app = "${inputs'.helium.packages.default}/Applications/Helium.app";
      utis = [
        "public.html"
        "public.xhtml"
      ];
      schemes = [ "http" ];
    };
  };
}
