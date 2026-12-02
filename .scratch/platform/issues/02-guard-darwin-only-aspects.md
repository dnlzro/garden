# 02: Guard `macos.dock-apps` and `macos.file-handlers` on non-darwin hosts

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §4). Unverified: confirm against the current code before acting.

`macos.dock-apps` and `macos.file-handlers` write `targets.darwin.*` and run dutix. Make them no-ops, or throw clearly, on non-darwin hosts (`modules/aspects/macos/dock-apps.nix`, `modules/aspects/macos/file-handlers/default.nix`).
