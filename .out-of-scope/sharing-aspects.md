# Sharing aspects outside this flake

This flake isn't packaged for others to use. Its aspects aren't exported as a Den namespace, and there's no example consumer flake to keep them working elsewhere.

## Why this is out of scope

The aspects are written for this setup: they read this flake's packages through `self'`, its users' keys and identities, and its conventions (e.g., `core.home-symlinks` expects a checkout at `home.flakeDirectory`). Making them shareable would mean a stable API, passing dependencies in (e.g., dutix for `macos.file-handlers`), and an in-tree consumer to test against, all to support users that don't exist.

If someone wants an aspect, the code is there to copy, as this flake copies from Den's guides and other flakes.

## Prior requests

- [sharing/01: Package the strongest aspects in an exported den namespace](../.scratch/sharing/issues/01-export-garden-den-namespace.md)
- [sharing/02: Add an in-tree consumer for each shareable aspect](../.scratch/sharing/issues/02-example-consumer-flake.md)
