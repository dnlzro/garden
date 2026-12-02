# 04: Add a flake check for the strict schema

**Status:** needs-triage

**Related:** [upstream/05: Adopt den's `strict` aspect flake module](../../upstream/issues/05-adopt-den-strict-aspects.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §7). Unverified: confirm against the current code before acting.

Add a negative flake check: an undeclared host or user attribute fails (`modules/den/schema/strict.nix`).
