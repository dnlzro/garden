# Comments

A comment is any `#` or `/* */` comment in a `.nix` file, including comments in shell or other code embedded in Nix strings. Its reader is someone working on the code. The `description` of an aspect, option, or Den attribute is documentation, not a comment.

## The test

A comment stays when it says something a reader can't work out from this repo:

- **What outside software does** with a value: NixOS or Home Manager modules, nixpkgs, Den, or the service itself. `domain = "domain1"` in the Pangolin aspect keeps its comment, because that ID comes from how NixOS's Pangolin module writes Pangolin's config.
- **Why we chose something**, especially a non-default or security setting. `prefer_wildcard_cert` keeps its comment, because turning it off puts our domains in public certificate logs, and no name we control can say that.
- **A gotcha whose failure won't point at its cause**, such as an infinite recursion or an evaluation-order trap.
- **When a workaround can go**: the upstream issue or PR, or the version that fixes it.
- **Planned work** marked `TODO:`. It's the user's backlog.
- **Functional text** that only looks like a comment: shebangs, `# shellcheck disable=`, and markers a script writes out, like `# BEGIN home-symlinks`.

Every other comment is cut. Typical ones restate the code or the setting's name ("Configure agenix settings" above `age = {`), name the section below them, hold commented-out code, or repeat what upstream's option docs answer in one lookup with no reason of ours added.

A comment stating a rule ("must be the last pipe", "don't remove") is often better as _encode_.

## Extra verdict

- _reshape_: explains a surprise in our own code. Name the change that makes the code need no explanation: a clearer name, a stricter type, or a simpler structure.

## Shape

- Wrap at 80 columns.
- A short noun phrase is fine as a label on a binding ("Every service from every host, with `site` set to the host it's on"). Anything longer is whole sentences, with their articles and verbs.
- Start a gotcha with `NOTE:` and planned work with `TODO:`. Separate a `NOTE:` from the comment above it with a bare `#` line.
