# 01: Return to upstream `agenix-rekey`

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §5). Unverified: confirm against the current code before acting.

`agenix-rekey` points at the `github:dnlzro/agenix-rekey` fork for a macOS `generate` fix. The original PR, oddlama/agenix-rekey#145, was closed without merging. Re-submit it, and switch back to upstream once it's merged (`modules/aspects/secrets/agenix.nix`).
