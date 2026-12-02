# 04: Decide whether `hostId` should survive a host rename

**Status:** needs-triage

**Related:** [platform/03: Fix the leading tab in `hostname`'s NixOS `machine-info`](03-fix-hostname-machine-info-whitespace.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §4). Unverified: confirm against the current code before acting.

`hostId` is derived from the hostname (`modules/aspects/core/hostname.nix`). That's fine, but it changes if the host is renamed, which matters for ZFS imports.
