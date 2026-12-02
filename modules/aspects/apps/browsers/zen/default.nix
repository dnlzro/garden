{
  aspectPath,
  inputs,
  lib,
  ...
}:
let
  description = ''
    The Zen browser (beta, renamed to plain "Zen"), with its add-ons, bookmarks,
    policies and profiles set by Home Manager. Bookmarks added in Zen itself are
    overwritten on each switch. It can be pinned to the dock, and made the default
    for web pages and links (see macos.dock-apps and macos.file-handlers).
  '';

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
    inherit description;

    homeManager =
      { config, inputs', ... }:
      {
        imports = [
          inputs.zen-browser.homeModules.beta
          ./_addons.nix
          # NOTE: Nearly all profile options (bookmarks, settings, containers, etc.)
          # come from Home Manager's Firefox module, which Zen's module imports.
          # Zen-specific ones (spaces, pins, sessions) come from Zen's own module.
          # `force = true` overwrites the browser's bookmarks on each rebuild, so
          # bookmarks added in Zen are lost.
          ./_bookmarks.nix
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
