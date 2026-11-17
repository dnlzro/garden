{ aspectPath, lib, ... }:
let
  description = ''
    Pins the given aspects' apps to the macOS dock.

    Each aspect declares its `.app` path under the `dock-apps` quirk:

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

  quirks = import ../../_lib/quirks.nix { inherit lib; };
in
{
  den.quirks.dock-apps.description = ''
    Paths to the `.app` bundles an aspect adds to the macOS dock. Emit a list
    of paths, or a function that returns one. Read by macos.dock-apps.
  '';

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    __functor = _self: apps: _: {
      name = quirks.name "dock-apps" apps;

      homeManager = args: {
        targets.darwin.defaults."com.apple.dock".persistent-apps = lib.unique (
          lib.flatten (quirks.collect "dock-apps" "dock-apps" args apps)
        );
      };
    };
  };
}
