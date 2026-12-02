# 01: Move the OpenCode/Zed integration out of gram

**Status:** needs-triage

**Related:** [settings/05: Decide which aspect owns `EDITOR`](../../settings/issues/05-editor-owns-editor-variable.md), [platform/01: Move or guard gram's macOS-only parts](../../platform/issues/01-guard-gram-macos-only-parts.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §1). Unverified: confirm against the current code before acting.

Gram sets OpenCode environment variables (`modules/aspects/apps/gram/default.nix`). Put them in the opencode aspect, conditional on gram being present, or in a small `apps.ai.opencode.gram` nested aspect.
