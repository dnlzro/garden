# 03: Validate `file-types` records, with flake checks

**Status:** needs-triage

**Related:** [platform/02: Guard `macos.dock-apps` and `macos.file-handlers` on non-darwin hosts](../../platform/issues/02-guard-darwin-only-aspects.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §3, §7). Unverified: confirm against the current code before acting.

`file-types` records are untyped (an `app` plus three lists). Validate the shape in one place, where `macos.file-handlers` reads it, and throw with the aspect name.

Add flake checks: `file-handlers` keeps the first app for a duplicate type, and throws on a missing `app` or an unknown key.
