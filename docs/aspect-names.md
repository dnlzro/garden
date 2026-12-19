# Aspect names

Each file under `modules/aspects/` writes out the name of the aspect it defines, and the name matches the file's path. `modules/aspects/apps/git.nix` (or `apps/git/default.nix`) defines `den.aspects.apps.git`:

```nix
{
  den.aspects.apps.git = {
    homeManager.programs.git.enable = true;
  };
}
```

The flake, and Pleasance, import their `modules/` folders with plain [import-tree](https://github.com/denful/import-tree), and nothing is passed in. The `aspect-paths` check fails if a file doesn't define the aspect its path names, so the path and the name can't drift apart.

## What it replaced

Until December 2026, a custom importer gave every file under `modules/aspects/` its path as an `aspectPath` argument, and each file named itself with `den.aspects = lib.setAttrByPath aspectPath { … }`. It followed [Den discussion #685](https://github.com/denful/den/discussions/685). It saved typing each name once, but:

- A file only worked with that importer. Copied into another Den flake, or imported from one, it failed with a missing `aspectPath` argument.
- Reading a file didn't tell you its name, and searching for `den.aspects.apps.git` found nothing.
- Its own settings were read back with `lib.getAttrFromPath aspectPath host.settings`, rather than `host.settings.apps.git`.

## Why not upstream the importer, or use a namespace

- **Upstreaming the importer** into Den as a battery would make it standard, but not portable: a file would still need whoever imports it to supply `aspectPath`. Den hasn't shipped anything like it (in #685, one maintainer suggested it might become a battery someday), and the [den public audit](https://github.com/sini/den-public-audit)'s reviews of about 100 configs don't mention any that do this. The best-rated config, sini's, writes each name out, matching the file's path, as this flake now does.
- **A [Den namespace](https://den.denful.dev/guides/namespaces/)** (`inputs.den.namespace "<name>" true`) groups aspects under a name and publishes them as a flake output. It doesn't name aspects after their files, so it doesn't replace the importer. It's how this flake will publish its reusable aspects, though, and written-out names make that easy: moving an aspect into a namespace means changing the start of its name, in the one file that defines it.

## What it means for Pleasance

Pleasance's files write out their names the same way, so a Private aspect still adds to the public aspect at the same path, because both files define the same `den.aspects` name, and Den merges them. The `aspect-paths` check covers Pleasance's files too.

_See [modules/meta/aspect-paths.nix](../modules/meta/aspect-paths.nix) and [modules/meta/pleasance.nix](../modules/meta/pleasance.nix)._
