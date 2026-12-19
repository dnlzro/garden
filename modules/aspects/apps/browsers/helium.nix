{
  flake-file.inputs.helium.url = "github:schembriaiden/helium-browser-nix-flake";

  den.aspects.apps.browsers.helium = {
    description = ''
      Helium, a private Chromium browser. It can be pinned to the Dock (see
      `macos.dock-apps`) and opened for web links (see `macos.file-handlers`).
    '';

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
