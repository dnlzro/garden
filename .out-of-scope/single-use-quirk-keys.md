# Quirk keys with a single producer and consumer

This flake doesn't add a **Quirk key** until there's a second **Producer** or **Consumer** for it, or one is actually planned. Until then, the one aspect that needs the data keeps it.

## Why this is out of scope

A quirk key is worth having when several aspects contribute to, or read, the same data without knowing about each other (e.g., `identity`, read by both `apps.git` and `apps.jj`). With a single producer and consumer, it's only indirection: a registered key, a consumer and maybe a policy, all to pass data from one aspect to itself.

Moving the data into a quirk key later is a small refactor, so wait for the second user.

## Prior requests

- [opencode/03: Add an `agent-instructions` quirk key](../.scratch/opencode/issues/03-agent-instructions-quirk-key.md): only OpenCode reads `AGENTS.md`.

[models/01](../.scratch/models/issues/01-models-quirk-key.md) (a `models` quirk key) was kept open instead, since more models are planned.
