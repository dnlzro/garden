# 02: Allow unfree packages per aspect instead of globally

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §1). Unverified: confirm against the current code before acting.

`core.nixpkgs` turns on `allowUnfree` for everything (`modules/aspects/core/nixpkgs.nix`). Den has an `unfree` battery for allowing specific packages per aspect.

Decide whether to switch. If so, each aspect that pulls in an unfree package declares it, and the global flag goes.
