# 01: Use the settings mirror or remove it

**Status:** needs-triage

**Related:** [settings/02: Make `macos.bennie` colours configurable per user](02-bennie-colours-setting.md), [settings/03: Make the opencode model a setting](03-opencode-model-setting.md), [settings/04: Make the parakeet model choice a setting](04-parakeet-model-setting.md), [settings/05: Decide which aspect owns `EDITOR`](05-editor-owns-editor-variable.md), [settings/06: Consider deriving `home.flakeDirectory` from a user schema field](06-derive-flake-directory-from-user-schema.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §2). Unverified: confirm against the current code before acting.

The settings mirror is wired for hosts and users (`modules/den/settings/settings.nix`), but no aspect declares `settings`.

Decide whether to keep it. If it stays, the candidate first users are filed as settings/02 to settings/05. If it goes, those need another home or get closed.
