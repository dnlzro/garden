# 06: Have comin fetch this flake over HTTPS

**Status:** needs-triage

**Related:** [hosts/05: Revisit `core.pleasance-key`](05-revisit-pleasance-key.md)

**Source:** triage of hosts/05. Garden went public on 2026-12-10.

`core.comin` (`modules/aspects/core/comin/default.nix`) fetches this flake from `ssh://git@github.com/dnlzro/garden.git`, with its own read-only deploy key (`comin-ssh-key`). Now that the repo is public, comin can fetch it from `https://github.com/dnlzro/garden.git` with no key at all. comin's own README uses an HTTPS remote with no `auth` in its example.

What could go:

- The remote's `auth` block, and `age.secrets.comin-ssh-key`.
- `modules/aspects/core/comin/ssh-key.{age,pub}`, and their rekeyed copies (`.secrets/rekeyed/{aloe,rose}/…-comin-ssh-key.age`).
- The deploy key on GitHub (the one titled `comin`). Remove it only once every comin host has switched to the HTTPS remote.
- The NOTE in `core.pleasance-key`'s description about being a separate key from comin's.

Things to keep in mind:

- Pleasance is still private, so building the configuration still fetches it over SSH with `core.pleasance-key` (root's SSH config). That doesn't change.
- `core.comin` includes `core.github-known-hosts`. pleasance-key includes it too, so it stays on every host either way. comin may not need it anymore, though.
- comin on aloe polls every 60 seconds. Check that anonymous HTTPS fetches that often don't run into GitHub's limits.
