# 05: Revisit `core.pleasance-key`

**Status:** needs-triage

**Source:** a note in my prose review (`.scratch/desloppify/notes.md`), on `core.pleasance-key`'s description.

Revisit the whole `core.pleasance-key` aspect (`modules/aspects/core/pleasance-key/default.nix`), and whether its idea is the right one.

What it does today: every host (it's in the default aspect, `modules/den/defaults.nix`) gets one shared, read-only GitHub deploy key for pleasance, as an agenix secret rekeyed for each host. root's SSH config uses it for github.com, so root can fetch pleasance (e.g., for `sudo nixos-rebuild`, or comin). Users still fetch with their own SSH keys. It has to be a separate key from `core.comin`'s, since GitHub doesn't allow one deploy key on more than one repo. The bootstrap (`modules/meta/bootstrap`) first switches without pleasance, so agenix can decrypt this key before the full switch (`garden.bootstrap.privateInputs` in `modules/meta/pleasance.nix`).
