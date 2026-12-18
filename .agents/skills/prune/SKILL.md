---
name: prune
description: Prunes this repo's comments and documentation. Cuts what the reader can already see, tightens the rest, and moves each piece to where it belongs. Use when the user asks to prune, trim, or clean up comments or docs.
disable-model-invocation: true
---

# Prune

Prune the text in scope, so that each piece left earns its place, in the place it belongs. Go piece by piece, and give each one a verdict.

A piece is one comment, or one unit of documentation: a `description` string, or a section of a Markdown file. Each kind has its own reader and its own test:

- **Comments**: for someone working on the code → See [reference/comments.md](reference/comments.md)
- **Documentation**: for someone using what the code produces → See [reference/documentation.md](reference/documentation.md)

For every piece you tighten and every destination you write:

- **Style**: wording rules → See [reference/style.md](reference/style.md)

## Scope

The caller can name what to prune, `comments` or `docs`, followed by files, directories, or revisions. Without `comments` or `docs`, prune both.

For named files or directories, every piece in them is in scope. Otherwise, the scope is the pieces the current change adds or edits since it branched off `main`:

```sh
jj diff --git --from 'fork_point(trunk() | @)'
```

`pleasance/` is a separate repository. Leave it out.

## Where things belong

| Material | Home |
|---|---|
| Why this value, or a gotcha on this line | A comment on that line |
| How one aspect works inside | Comments in the aspect |
| What one aspect gives you, and how to use it | The aspect's `description` |
| What one option or Den attribute means | Its `description` |
| A procedure a person follows for one aspect | A `README.md` beside the aspect; it stays in the `description` when it interpolates Nix values or an error message points to it |
| A term used across the repo | `GLOSSARY.md` |
| A decision that's hard to reverse, surprising, and a real trade-off | An ADR in `docs/adr/` |
| Background or rationale spanning several aspects | A page in `notes/` |

Write `GLOSSARY.md` entries and ADRs in the formats from the `domain-modeling` skill. Moved material leaves a one-line pointer to its new home only where a reader would otherwise wonder why. The pointer names the destination and carries no summary, so there's one copy to keep true.

## Verdicts

- _keep_: passes the test for its kind as written.
- _cut_: fails the test.
- _tighten_: passes, but is long-winded or unclear.
- _move_: belongs elsewhere; name the destination from the table.
- _encode_: states a rule Nix can enforce, through an assertion, an option type, a `throw`, or a check in `nix flake check`; name the check.

Each kind's reference adds its own verdicts.

## Workflow

Copy this checklist into your response, and check off each step as you finish it:

```
- [ ] 1. Inventory: every piece in scope has one verdict
- [ ] 2. Verify: every claim is verified, refuted, or flagged
- [ ] 3. Cut and tighten: in-file verdicts applied; `nix fmt` changes nothing
- [ ] 4. Propose: user approved or declined each remaining verdict
- [ ] 5. Apply: approved proposals applied; `nix flake check` passes
- [ ] 6. Report
```

**1. Inventory.** List every piece in scope by `file:line`, with its kind and one verdict. Done when every piece in scope has exactly one verdict.

**2. Verify.** Check each claim a _keep_, _tighten_, or _move_ rests on: read the upstream module or source (`nix eval`, `nix flake metadata`, or the file in the store), or evaluate the code. A refuted claim becomes _cut_, or _tighten_ to the truth. An unverifiable claim stays, flagged in the report. Done when each claim is verified, refuted, or flagged.

**3. Cut and tighten.** Apply every _cut_ and _tighten_, plus each _move_ within the same file. The result keeps every fact that passes the test and drops the rest. Run `nix fmt`. If it changes anything, review the change and run it again. Go on only when `nix fmt` changes nothing.

**4. Propose.** Show the user each remaining verdict, which changes code or another file: the piece, the change or destination, and one line of why. Wait for the user to approve or decline each one.

**5. Apply.** For an approved _move_, write the destination, then cut the piece or shrink it to a pointer. For an approved code change, make it, then cut what the reader can now see without the piece. When any code changed, run `nix flake check`. If it fails, fix the cause and run it again. Go on only when it passes.

**6. Report.** Give the count for each verdict, the flagged claims, the declined proposals, and anything left open.
