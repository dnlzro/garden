# 05: Make fonts a proper unit

**Status:** needs-triage

**Related:** [platform/01: Move or guard gram's macOS-only parts](../../platform/issues/01-guard-gram-macos-only-parts.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §9). Unverified: confirm against the current code before acting.

Fonts are packages only (`modules/aspects/fonts/*.nix`). Consider a `fonts` aspect that also sets fontconfig/defaults, and consumers that reference the font: gram already uses `Cultivar` (`modules/aspects/apps/gram/settings.jsonc`), so include `fonts.cultivar` from gram. Unifora presumably comes from `pleasance`; guard it.
