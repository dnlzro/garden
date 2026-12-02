# 03: Add an `agent-instructions` quirk key

**Status:** needs-triage

**Related:** [models/01: Add a `models` quirk key for shared HF models](../../models/issues/01-models-quirk-key.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §3). Unverified: confirm against the current code before acting.

`AGENTS.md` is linked only into opencode (`modules/aspects/apps/ai/opencode/default.nix`). An `agent-instructions` quirk key would let other agents get the same instructions.
