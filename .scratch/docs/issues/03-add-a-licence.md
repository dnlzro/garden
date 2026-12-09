# 03: Add a licence

**Status:** needs-triage

**Source:** the history check before garden went public (2026-12-10).

Garden is public now, but it has no `LICENSE`, so by default nobody else may reuse any of it. There are two parts to this:

1. **Garden's own licence:** pick one, and add it as `LICENSE` at the root.
2. **Third-party content that's copied in:** keep its notices.
   - The 27 skills in `.agents/skills/` are copied from `mattpocock/skills` (pinned in `skills-lock.json`), which is MIT. MIT asks that its copyright and permission notice go with every copy, and the repo has none. Add upstream's `LICENSE` next to the skills (e.g., `.agents/skills/LICENSE`, or one for each skill).
   - `.agents/skills/pr/CREDITS.md` says part of `pr` is copied almost word for word from humanlayer's `show-me` skill. humanlayer is Apache-2.0, which asks for its licence and any `NOTICE` to go with copies.
   - Check anything else copied from upstream projects, such as the patches (e.g., `modules/aspects/core/comin/patches/`), for licences that need a notice.

The skills are only in local commits so far, not on GitHub. Ideally, their notice is in place before they're pushed.
