# 02: Add flake checks for `mkSymlink` paths

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §7). Unverified: confirm against the current code before acting.

Add flake checks that:

- `mkSymlink` throws for paths outside the flake (`modules/aspects/core/home-symlinks.nix`).
- Every `mkSymlink` target exists in the source tree. This would have caught the gram and opencode bugs. It is cheap at eval time: `builtins.pathExists` on the path literal.
