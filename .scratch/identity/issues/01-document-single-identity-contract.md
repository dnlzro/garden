# 01: Document and test the single-identity contract

**Status:** needs-triage

**Related:** [identity/02: Consider per-host identities](02-per-host-identities.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §3, §7). Unverified: confirm against the current code before acting.

`single-identity` gives explicit missing/duplicate semantics (`modules/den/quirks/identity.nix`). Document that the throw is the intended contract, and add a negative flake check: two `identity` quirks on one user throw.
