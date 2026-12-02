# 06: Consider deriving `home.flakeDirectory` from a user schema field

**Status:** needs-triage

**Related:** [settings/01: Use the settings mirror or remove it](01-use-or-remove-settings-mirror.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §2). Unverified: confirm against the current code before acting.

`home.privateDirectory` now defaults from `home.flakeDirectory`, so a different checkout location is a single override. But it's still per-user HM config rather than schema data (`modules/den/defaults.nix`). Consider moving it to a user schema field.
