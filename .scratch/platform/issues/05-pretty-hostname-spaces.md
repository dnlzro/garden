# 05: Put spaces between words in pretty hostnames

**Status:** needs-triage

**Related:** [platform/03: Fix the leading tab in `hostname`'s NixOS `machine-info`](03-fix-hostname-machine-info-whitespace.md), [verification/05: Optionally, add nix-unit tests for the helpers](../../verification/issues/05-nix-unit-helpers.md)

**Source:** found while fixing platform/03.

`toPrettyName` (`modules/aspects/core/hostname.nix`) splits a hostname on `-` and `_`, capitalizes each part, and joins them with nothing in between, so `rose-linux` becomes `RoseLinux`. It should be `Rose Linux`.

This name feeds both darwin's `networking.computerName` and NixOS's `PRETTY_HOSTNAME` in `machine-info`, so both change.
