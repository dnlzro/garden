{
  aspectPath,
  inputs,
  lib,
  ...
}:
let
  # Rename the app to "Zen", so it isn't "Zen Browser (Beta)"
  zenPackage =
    inputs':
    inputs'.zen-browser.packages.beta-unwrapped.override {
      applicationName = "Zen";
    };

  zenApp = inputs': "${zenPackage inputs'}/Applications/Zen.app";
in
{
  flake-file.inputs = {
    # The beta branch only moves on beta releases (main also gets twilight bumps)
    zen-browser.url = "github:0xc000022070/zen-browser-flake/beta";
    firefox-addons.url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
  };

  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, inputs', ... }:
      {
        imports = [
          inputs.zen-browser.homeModules.beta
          ./_addons.nix
          ./_policies.nix
          ./_profiles.nix
        ];

        programs.zen-browser = {
          enable = true;
          unwrappedPackage = zenPackage inputs';
        };

        # Don't warn about overwriting profiles.ini
        home.file."${config.programs.zen-browser.configPath}/profiles.ini".force = true;
      };

    dock-apps = { inputs', ... }: [ (zenApp inputs') ];

    file-types =
      { inputs', ... }:
      {
        app = zenApp inputs';
        utis = [
          "public.html"
          "public.xhtml"
        ];
        schemes = [ "http" ];
      };
  };
}
