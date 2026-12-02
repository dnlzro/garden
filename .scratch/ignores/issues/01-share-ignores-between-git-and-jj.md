# 01: Have jj share git's ignores

**Status:** needs-triage

**Related:** [ignores/02: Decide what `macos.gitignore` owns](02-decide-macos-gitignore-ownership.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §3). Unverified: confirm against the current code before acting.

Ignore contributions currently come from both direnv and macOS (`modules/aspects/apps/shell/direnv.nix`, `modules/aspects/macos/gitignore.nix`) and merge into git's ignores through HM list merging. jj (`modules/aspects/apps/jj.nix`) should get the same ignores, perhaps by turning `git.ignores` into a quirk key or shared list.

Verify first: jj may already read git's global excludes file (where HM writes `programs.git.ignores`), in which case this already works.
