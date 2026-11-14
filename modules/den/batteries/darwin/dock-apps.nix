{ lib, rootPath, ... }:
let
  description = ''
    Pins the given aspects' apps to the macOS dock.

    Each aspect declares its `.app` path under the `dock-apps` quirk:

      den.aspects.apps.foo = {
        dock-apps = { pkgs, ... }: [
          "''${pkgs.foo}/Applications/Foo.app"
        ];
      };

    Then point the battery at the aspects whose apps you want pinned:

      den.aspects.my-user.includes = [
        (den.batteries.dock-apps [ den.aspects.apps.foo ])
      ];

    The battery only selects; it does not include the app aspects themselves. i.e., include them normally so they stay installed even when unpinned.

    Docked apps are set through Home Manager, so each user pins their own apps.
  '';

  batteries = import ../_lib.nix { inherit lib rootPath; };
in
{
  den.quirks.dock-apps.description = ''
    Paths to the `.app` bundles an aspect adds to the macOS dock. Emit a list
    of paths, or a function that returns one. Read by the `dock-apps` battery.
  '';

  den.batteries.dock-apps = {
    inherit description;

    __functor = _self: apps: _: {
      name = batteries.name "dock-apps" apps;

      homeManager = args: {
        targets.darwin.defaults."com.apple.dock".persistent-apps = lib.unique (
          lib.flatten (batteries.collectQuirk "dock-apps" "dock-apps" args apps)
        );
      };
    };
  };
}
