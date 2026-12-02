# 05: Optionally, add nix-unit tests for the helpers

**Status:** needs-triage

**Related:** [verification/02: Add flake checks for `mkSymlink` paths](02-check-mksymlink-paths.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §7). Unverified: confirm against the current code before acting.

Optionally, add nix-unit tests for the helpers (`toPrettyName`, `toHandlers`, and `mkSymlink`, from verification/02):

- `toPrettyName`: e.g. `rose-linux` becomes `Rose Linux`, `my-macos-vm` becomes `My macOS VM` (see platform/05).
- `mkSymlink` throws for a path outside the flake, and for a file that doesn't exist in it (`modules/aspects/core/home-symlinks.nix`).
