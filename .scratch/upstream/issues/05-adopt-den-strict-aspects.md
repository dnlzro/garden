# 05: Adopt den's `strict` aspect flake module

**Status:** needs-triage

**Related:** [verification/04: Add a flake check for the strict schema](../../verification/issues/04-strict-schema-check.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §11). Unverified: confirm against the current code before acting.

Adopt den's `strict` aspect flake module once it supports path-derived nested aspects, and remove the hand-rolled copy (`modules/den/schema/strict.nix`). Consider opening a den issue describing the conflict.
