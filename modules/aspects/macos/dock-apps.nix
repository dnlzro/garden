{
  aspectPath,
  den,
  garden,
  lib,
  ...
}:
let
  inherit (garden.lib) nameOfAspect;

  dockApps = garden.lib.readAspectMetadata {
    selector = "dock-apps";
    key = "dock-apps";
    option = lib.mkOption {
      type = with lib.types; listOf str;
      description = ''
        The `.app` paths an app aspect pins to the Dock, in order, as a
        function called with only `pkgs`, `inputs'`, and `self'`.
      '';
    };
  };

  description = ''
    Pins the given aspects' apps to the macOS Dock. It replaces the whole list
    of pinned apps, so each switch unpins any app you pinned by hand.

    Each aspect declares its `.app` paths under `dock-apps` (see the
    `dockApps` option below):

      den.aspects.apps.foo = {
        dock-apps = { pkgs, ... }: [
          "''${pkgs.foo}/Applications/Foo.app"
        ];
      };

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
  # App aspects carry `dock-apps` as metadata. Reserving it stops Den from
  # dispatching it as a class or nested aspect; the selector below reads it
  # instead, and checks it against `dockApps`.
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
        {
          targets.darwin.defaults."com.apple.dock".persistent-apps = lib.unique (
            lib.concatMap (app: dockApps app { inherit pkgs inputs' self'; }) apps
          );
        };
    };
  };
}
