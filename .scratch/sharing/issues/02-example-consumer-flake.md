# 02: Add an in-tree consumer for each shareable aspect

**Status:** needs-triage

**Blocked by:** [sharing/01: Package the strongest aspects in an exported den namespace](01-export-garden-den-namespace.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §5). Unverified: confirm against the current code before acting.

Add an in-tree consumer for each shareable aspect, e.g. a `templates/` or `examples/` flake that uses `home-symlinks` + `file-handlers` on a dummy user.
