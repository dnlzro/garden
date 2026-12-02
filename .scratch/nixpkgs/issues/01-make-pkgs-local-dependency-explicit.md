# 01: Make aspects' `pkgs.local` dependency explicit

**Status:** needs-triage

**Related:** [sharing/01: Package the strongest aspects in an exported den namespace](../../sharing/issues/01-export-garden-den-namespace.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §1, §5). Unverified: confirm against the current code before acting.

These aspects use the `pkgs.local` overlay from `core.nixpkgs` (`modules/aspects/core/nixpkgs.nix`) without saying so:

- `modules/aspects/apps/vicinae/default.nix`
- `modules/aspects/apps/rift/default.nix`
- `modules/aspects/apps/ai/t3code/default.nix`
- `modules/aspects/apps/ai/parakeet-mlx.nix`
- `modules/aspects/fonts/cultivar.nix`
- `modules/aspects/macos/bennie.nix`
- `modules/aspects/macos/pared.nix`
- `modules/aspects/macos/file-handlers/default.nix`

Options:

- Use `self'.packages.<name>`, as `agenix.nix` already does, so the aspect has no overlay prerequisite.
- Or have each aspect include `core.nixpkgs`.
- Or move the overlay into `den.default`.

`macos.file-handlers` is a candidate for sharing outside this repo, so it should be self-contained: take dutix as an argument, or use `self'.packages.dutix`, instead of `pkgs.local.dutix`.
