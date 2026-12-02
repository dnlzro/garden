# 06: Drop the pre-commit no-checks overlay

**Status:** needs-triage

**Source:** a TODO comment in `pkgs/overlays/pre-commit-no-checks.nix`, removed when this issue was filed.

`pkgs/overlays/pre-commit-no-checks.nix` skips pre-commit's tests (see the comment there for why). Delete it once nixpkgs-unstable includes NixOS/nixpkgs#592136.
