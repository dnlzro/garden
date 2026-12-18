# Documentation

Documentation is for someone using what the code produces: a feature an aspect adds, a preference an option sets, or a host the flake configures. That reader never opens the code, so each piece has to stand on its own.

A unit of documentation is one of these:

- The `description` of an aspect, an option, or a Den attribute, and an option's `defaultText` or `example`.
- A package's `meta.description`.
- A section of a Markdown file: a `README.md`, `GLOSSARY.md`, or a page in `docs/`.

Some strings are named `description` but are used at runtime: a systemd unit's `description`, or `users.users.<name>.description`. They aren't documentation. `AGENTS.md` and skills are written for agents; leave them out too.

`docs/` holds personal essays (besides its index, `docs/README.md`), where the user's voice matters. Verify their facts and references, and leave their wording alone.

## What the reader already sees

Documentation adds to what the reader sees without it:

- **An option**: its name, type, default, and example, rendered beside the description. "The corten-matrix package to use." repeats all four.
- **An aspect**: its name, and the options it declares, each with its own description.
- **A Den attribute**: its name.

## The test

A piece stays when it tells the reader something they need, and can't see from the above:

- **What it does for them**: the effect on the host, the service, or their files.
- **What a value means**: units, the valid range, and what happens when it's unset or `null`.
- **How it interacts** with other options, aspects, or hosts.
- **What they have to do themselves**: setup, a login, a key to generate, a restart.
- **A trap they'll hit using it**, and how to get out of it.

Everything else is cut, or moved to a comment if it explains how the code works. A piece fails when it points into the code ("see `pangolin-acme-sync` below"), since the reader won't follow it.

Prefer one copy. An aspect's `description` names its options, and leaves describing them to the options' own descriptions. A procedure lives in one place, a `README.md` or a `description`.

## Verifying

Check every option name, command, path, and default a piece names. Each one must exist and match the code today.

## Encoding

An _encode_ cuts prose only when the rendered docs show the rule. `types.ints.between 1 64` shows up as the option's type, so "between 1 and 64" can go. `lib.mkPackageOption` writes a package option's whole description. A rule enforced by an assertion is invisible to the reader, so its prose stays.

## Extra verdict

- _gap_: something the reader needs is missing, such as what's left after a cut reference into the code, or an option nobody can use without reading the code. Name what's missing. Report it; don't write it.

## Shape

- Address the reader as "you".
- Start with what the thing does.
- Descriptions are Markdown. Use headings (`## Usage`) only in long aspect descriptions.
- Give the smallest example that's still valid.
- In a Nix string, wrap at 80 columns. In a Markdown file, keep each paragraph on one line; `nix fmt` doesn't wrap Markdown.
