{
  aspectPath,
  den,
  garden,
  lib,
  ...
}:
let
  inherit (garden.lib) nameOfAspect;

  description = ''
    Pins the given aspects' apps to the macOS dock.

    Each aspect declares its `.app` path under `dock-apps`:

      den.aspects.apps.foo = {
        dock-apps = { pkgs, ... }: [
          "''${pkgs.foo}/Applications/Foo.app"
        ];
      };

    Then point this aspect at the aspects whose apps you want pinned:

      den.aspects.my-user.includes = [
        (den.aspects.macos.dock-apps [ den.aspects.apps.foo ])
      ];

    This aspect only selects; it does not include the app aspects themselves.
    i.e., include them normally so they stay installed even when unpinned.

    Docked apps are set through Home Manager, so each user pins their own apps.
  '';
in
{
  # App aspects carry `dock-apps` as plain metadata
  #
  # NOTE: Den doesn't process it automatically. Instead, the selector below
  # reads it from the aspects it's given.
  den.reservedKeys = [ "dock-apps" ];

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    __functor = _self: apps: {
      name = "dock-apps(${lib.concatMapStringsSep "," nameOfAspect apps})";

      # Restarts the Dock when the pinned apps change
      includes = [ den.aspects.macos.defaults.apply ];

      homeDarwin =
        {
          pkgs,
          inputs',
          self',
          ...
        }:
        let
          # NOTE: An app's `dock-apps` only gets the arguments passed here
          dockApps =
            app:
            (app.dock-apps or (throw "dock-apps: ${nameOfAspect app} does not declare `dock-apps`")) {
              inherit pkgs inputs' self';
            };
        in
        {
          targets.darwin.defaults."com.apple.dock".persistent-apps = lib.unique (lib.concatMap dockApps apps);
        };
    };
  };
}
