When specifying a new input, I prefer to co-locate that input with the configuration it supports, instead of specifying all inputs centrally in `flake.nix`. `flake-file` makes this possible: add an input using `flake-file.inputs.*`, and regenerate `flake.nix` using `nix run .#write-flake`.

However, if you write your Nix modules this way, you may encounter a sort of "chicken or the egg" problem...

For example, here's a module that configures `devshell`:

```nix
{ inputs, ... }: {
  # Define the new input
  flake-file.inputs.devshell.url = "github:numtide/devshell";

  # Import its flake-parts module
  imports = [ inputs.devshell.flakeModule ];

  # Configure its flake-parts module
  perSystem = { pkgs, ... }: {
    devshells = {
      default.devshell = {
        packages = with pkgs; [
          nixd
          nh
        ];
      };
    };
  };
}
```

If you add this to your flake and attempt to run `nix run .#write-flake`, you'll get an `error: attribute 'devshell' missing`. This is because Nix evaluated the flake before the `write-flake` script even had a chance to add the new `devshell` input. Thus, `inputs` has no attribute `devshell`, at least not yet.

One way around this is to start by only including the `flake-file.inputs.devshell.url = "github:numtide/devshell";` line (or to comment out the lines that break evaluation). Then you'll be able to run `write-flake`, the input will be added, and you can restore the rest of the file's content. This is the "egg before the chicken" solution.

But ideally, it would be possible to simply drop one of these modules into any `flake-parts`/`flake-file` configuration as-is, and nothing will break. i.e., we want the chicken and the egg in the same file at the same time. To do this, we can add guards that check for the existence of the input before we actually try to use it:

```nix
{ lib, inputs, ... }: {
  flake-file.inputs.devshell.url = "github:numtide/devshell";

  # NEW: Add `inputs ? devshell` guard
  imports = lib.optional (inputs ? devshell) inputs.devshell.flakeModule;

  # NEW: Add `inputs ? devshell` guard
  perSystem = { pkgs, ... }: lib.optionalAttrs (inputs ? devshell) {
    devshells = {
      default.devshell = {
        packages = with pkgs; [
          nixd
          nh
        ];
      };
    };
  };
}
```

As before, when we run `nix run .#write-flake` for the first time, `inputs` has no attribute `devshell`. But now we've handled it, so no evaluation error.

## Missing inputs shouldn't go unnoticed

A guard's downside is that it's quiet. Once the flake is locked, a missing input should be loud, so this flake treats the two kinds of guard differently.

`write-flake` evaluates the flake's own modules (flake-parts' `imports`, `perSystem`, and the like), but never a host's `nixos` or `darwin` configuration. So:

- **Where the flake itself needs the input** (e.g., importing its flake-parts module), guard with `inputs ? <name>`, and register the input in `garden.optionalInputs`, with what the flake leaves out without it:

  ```nix
  garden.optionalInputs.devshell.leavesOut = [ "the dev shell" ];
  ```

  Every host then warns while the input is missing:

  ```
  evaluation warning: The `devshell` input isn't available, so the flake leaves out the dev shell (see /docs/inputs-chicken-or-the-egg.md).
  ```

- **Where only a host's configuration needs it** (an aspect or a host), don't guard. Use `garden.lib.requireInput`, which fails as soon as a host uses it, naming the input and what needs it:

  ```nix
  comin = garden.lib.requireInput "comin" "core.comin";
  ```

  ```
  error: core.comin needs the `comin` input, but flake.nix doesn't have it. Add
  it with `nix run .#write-flake` (see /docs/inputs-chicken-or-the-egg.md).
  ```

  Without this, a missing input would quietly drop a host from the fleet, or leave an aspect switched on but doing nothing.

  Den still resolves every aspect for the flake, and checks its Attribute values, so keep `requireInput` out of those. An Attribute value that needs a missing input breaks `write-flake` too.

Pleasance counts as missing when it has no modules, as when the bootstrap stubs it out with `--override-input pleasance path:/var/empty`. Its hosts then build without the private aspects, and warn about it.

Pleasance also sets `garden.domains.anonymous`, so without it, reading that domain fails with "garden.domains.anonymous isn't set". A host whose configuration needs the domain (like one that runs Pangolin or serves through it) can't build without Pleasance, and says so. The bootstrap is only for hosts that can. Since Den checks every Attribute value for every output, a value that needs the domain is left out without Pleasance, and registered like the other guards:

```nix
garden.optionalInputs.pleasance.leavesOut = [ "BookOrbit's Pangolin resource and Pocket ID client" ];

pangolin-resources = lib.optionals garden.optionalInputs.pleasance.available [
  {
    name = "BookOrbit";
    domain = garden.domains.anonymous.bookorbit;
    port = 3000;
  }
];
```

Den flattens a list of values, so an empty one emits nothing. The same goes for a part of a host's configuration that a bootstrapped host would otherwise need the domain for, like Pangolin's CLI client on Rose.

_See [modules/meta/inputs.nix](../modules/meta/inputs.nix)._
