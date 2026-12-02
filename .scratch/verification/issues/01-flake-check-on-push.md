# 01: Run `nix flake check` on every push

**Status:** needs-triage

**Related:** [verification/07: Build darwin hosts before the update job commits](07-build-darwin-hosts-before-update-commits.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §7). Unverified: confirm against the current code before acting.

`nix flake check` only runs in the daily `update` job (`modules/meta/ci`). Run it on every push.
