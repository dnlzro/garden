T3 Code comes from llm-agents, already built, with its web frontend swapped for [one from my fork](https://github.com/dnlzro/t3code). The fork's `diff-editing` branch makes the diff pane editable from the start, with manual saves, and rewraps comments with Alt+Q.

Only the frontend is mine. It's a release on the fork, which [`t3code-web`](../pkgs/by-name/t3code-web.nix) downloads, so no machine has to compile anything.

## When T3 Code updates

A frontend only works with the version of T3 Code it was made from. When llm-agents moves to a newer one, the flake warns that `t3code-web` is left out, and T3 Code goes back to its own frontend. To bring the changes back, in a checkout of the fork:

1. Rebase `diff-editing` onto the new version's tag (e.g., `v0.1.19`), and install the dependencies with `pnpm install`.
2. Run `scripts/build-web-release.sh 0.1.19 <folder>`.
3. Push the branch, and publish the tarball as a release tagged `web-0.1.19.1`. The last number is our own, for releasing more than once per version.

The nightly update picks up the release, or `nix run .#update` does it right away.

_See [modules/aspects/apps/ai/t3code](../modules/aspects/apps/ai/t3code/default.nix)._
