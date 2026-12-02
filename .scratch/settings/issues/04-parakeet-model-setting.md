# 04: Make the parakeet model choice a setting

**Status:** needs-triage

**Blocked by:** [settings/01: Use the settings mirror or remove it](01-use-or-remove-settings-mirror.md)

**Related:** [models/01: Add a `models` quirk key for shared HF models](../../models/issues/01-models-quirk-key.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §2). Unverified: confirm against the current code before acting.

The parakeet model choice is hard-coded (`modules/aspects/apps/ai/parakeet-mlx.nix`). Make it a setting.
