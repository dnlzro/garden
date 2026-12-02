# 05: Decide which aspect owns `EDITOR`

**Status:** needs-triage

**Blocked by:** [settings/01: Use the settings mirror or remove it](01-use-or-remove-settings-mirror.md)

**Related:** [opencode/01: Move the OpenCode/Zed integration out of gram](../../opencode/issues/01-move-opencode-env-out-of-gram.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §2). Unverified: confirm against the current code before acting.

Gram/Zed is the `EDITOR` choice (`modules/aspects/apps/gram/default.nix`). Should whichever editor aspect is selected own `EDITOR`, perhaps through a setting?
