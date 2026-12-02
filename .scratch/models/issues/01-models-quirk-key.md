# 01: Add a `models` quirk key for shared HF models

**Status:** needs-triage

**Related:** [settings/04: Make the parakeet model choice a setting](../../settings/issues/04-parakeet-model-setting.md), [opencode/03: Add an `agent-instructions` quirk key](../../opencode/issues/03-agent-instructions-quirk-key.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §3, §10). Unverified: confirm against the current code before acting.

Let aspects request Hugging Face models through a `models` quirk key, and have one consumer build a shared `HF_HUB_CACHE`. Parakeet (`modules/aspects/apps/ai/parakeet-mlx.nix`) is the first consumer.
