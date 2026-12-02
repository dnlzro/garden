# 01: Write a `README.md`

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §6). Unverified: confirm against the current code before acting.

Cover:

- [ ] what the repo is (link `notes/gardening.md`);
- [ ] the entry path: `flake.nix` → `outputs.nix` → `modules/` (meta / den / aspects / hosts / users);
- [ ] how aspect names come from paths (`modules/meta/_import-modules.nix`), and why strict aspects are off (`modules/den/schema/strict.nix`);
- [ ] what the `garden` module argument holds, and what doesn't belong in it (`modules/meta/garden/default.nix`);
- [ ] how to add a host (including the darwin UID requirement and the bootstrap in `modules/meta/bootstrap`);
- [ ] how to add a user (age identity generation, `identity` quirk key);
- [ ] how to add an aspect, and where to include it (role vs host vs user);
- [ ] how to add an input (`flake-file` + `inputs ? x` guards, `nix run .#write-flake`);
- [ ] how to add a secret (point at the `secrets.agenix` description);
- [ ] how to build and switch (e.g. `nh darwin switch .`);
- [ ] what `pleasance` is and what happens when it's missing;
- [ ] the aspects that carry a `description` (`core.define-user`, `core.hostname`, `core.home-symlinks`, `secrets.*`, `macos.dock-apps`, `macos.file-handlers`);
- [ ] an index of `notes/`, or a link to each note.
