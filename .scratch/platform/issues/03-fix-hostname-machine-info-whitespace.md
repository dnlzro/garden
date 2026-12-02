# 03: Fix the leading tab in `hostname`'s NixOS `machine-info`

**Status:** needs-triage

**Related:** [platform/04: Decide whether `hostId` should survive a host rename](04-stable-host-id.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §4). Unverified: confirm against the current code before acting.

Now that there are NixOS hosts, `hostname`'s NixOS arm matters: `machine-info` gets a leading tab inside the `''` string (`modules/aspects/core/hostname.nix`).
