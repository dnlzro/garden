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
    Pins the given aspects' apps to the macOS Dock. It replaces the whole list
    of pinned apps, so each switch unpins any app you pinned by hand.

    Each aspect declares its `.app` path under `dock-apps`:

      den.aspects.apps.foo = {
        dock-apps = { pkgs, ... }: [
          "''${pkgs.foo}/Applications/Foo.app"
        ];
      };

    `dock-apps` is called with only `pkgs`, `inputs'`, and `self'`.

    Then point this aspect at the aspects whose apps you want pinned:

      den.aspects.my-user.includes = [
        (den.aspects.macos.dock-apps [ den.aspects.apps.foo ])
      ];

    This aspect only selects; it doesn't include the app aspects themselves.
    Include them as usual, so their apps stay installed when unpinned.

    Docked apps are set through Home Manager, so each user pins their own apps.
  '';
in
{
  # App aspects carry `dock-apps` as plain metadata. Reserving it stops Den
  # from dispatching it as a class or nested aspect; the selector below reads
  # it instead.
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
