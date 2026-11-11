{ lib, ... }:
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

  # A producer for this quirk is either a plain value or a function of args.
  # If it's a function, call it with only the args it asks for (filtered from
  # the args the module was given; see usage below).
  resolve = args: v: if lib.isFunction v then v (lib.intersectAttrs (lib.functionArgs v) args) else v;
in
{
  den.quirks.dock-apps.description = ''
    Paths to the `.app` bundles an aspect adds to the macOS dock. Emit a list
    of paths, or a function that returns one. Read by the `dock-apps` battery.
  '';

  den.batteries.dock-apps = {
    inherit description;

    __functor = _self: apps: _: {
      name = "dock-apps(${builtins.concatStringsSep "," (map (a: a.name or "<anon>") apps)})";

      homeManager =
        args@{ inputs', pkgs, ... }:
        {
          targets.darwin.defaults."com.apple.dock".persistent-apps = lib.unique (
            lib.flatten (
              map (
                a:
                resolve args (a.dock-apps or (throw "dock-apps: ${a.name or "aspect"} does not declare dock-apps"))
              ) apps
            )
          );
        };
    };
  };
}
