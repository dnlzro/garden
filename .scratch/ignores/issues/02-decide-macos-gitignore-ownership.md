# 02: Decide what `macos.gitignore` owns

**Status:** needs-triage

**Related:** [ignores/01: Have jj share git's ignores](01-share-ignores-between-git-and-jj.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §1). Unverified: confirm against the current code before acting.

`macos.gitignore` sets git ignores (`modules/aspects/macos/gitignore.nix`) without enabling git. That's fine as HM list merging, but decide whether it belongs under `apps.git` as a darwin-only nested aspect.
