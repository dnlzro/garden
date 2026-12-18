I intend to make use of as many well-established Nix conventions as possible, unless there's a good reason to stray from them.

Conventions act as guardrails for myself, as I grow my garden, and for others, as they stumble through what I've created. They provide a baseline or default to compare other solutions to. And what's good enough for others is probably good enough for me.

One example of the role that conventions play in my flake is how I define local packages.

## Locally-defined `pkgs`

[pkgs-by-name-for-flake-parts](https://github.com/drupol/pkgs-by-name-for-flake-parts) is a [flake-parts](https://flake.parts/) module that...

> automatically loads Nix packages from a specified directory via `packagesFromDirectoryRecursive`. It transforms a directory tree containing package files suitable for `callPackage` into a corresponding attribute set of derivations that conforms to the Flake standard.

Put more simply, it allows me to define packages locally in the exact same way that `nixpkgs` defines its packages. This means I can easily vendor a package from `nixpkgs`, or contribute my local packages upstream, without any changes to the package files. Anyone familiar with the `callPackage` structure will find the packages in my flake just as familiar.
