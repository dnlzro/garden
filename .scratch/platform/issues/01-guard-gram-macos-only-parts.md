# 01: Move or guard gram's macOS-only parts

**Status:** needs-triage

**Related:** [opencode/01: Move the OpenCode/Zed integration out of gram](../../opencode/issues/01-move-opencode-env-out-of-gram.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §4). Unverified: confirm against the current code before acting.

`daniel` includes gram on every host (including `rose-linux`), but gram uses a `~/Library/Application Support` path (`modules/aspects/apps/gram/default.nix`). Move or guard the macOS-only parts.
