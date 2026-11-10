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
