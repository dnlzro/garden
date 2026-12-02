# 01: Package the strongest aspects in an exported den namespace

**Status:** needs-triage

**Related:** [nixpkgs/01: Make aspects' `pkgs.local` dependency explicit](../../nixpkgs/issues/01-make-pkgs-local-dependency-explicit.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §5). Unverified: confirm against the current code before acting.

When you want to share them, move these into an exported den namespace (`inputs.den.namespace "garden" true`). They're too specific to this setup to send upstream to den.

- `core.home-symlinks`: grade A.
- darwin define-user parity (`core.define-user`): grade A, needs the `uid` schema option from `modules/den/schema/user.nix`.
- `core.hostname` pretty name: grade A.
- `macos.file-handlers`: grade B. It runs dutix from `self'.packages`, which would be the consuming flake's packages, so take dutix as an argument (or from this flake's outputs) when exporting it.
- `macos.dock-apps`: grade B.
- `secrets.agenix` (post-quantum): grade B.
