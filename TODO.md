# TODO

Suggestions from a static audit of commit `8c45267` ([den configuration audit rubric](https://den-showcase.json64.dev/score-your-config/#the-prompt)). Nothing here was evaluated or built, so items marked _(verify)_ are hypotheses to confirm with `nix eval` before acting.

Paths are relative to the repo root. The bracketed tag says which audit category an item would move: D data flow, I isolation, S settings, R reuse, P platform, L docs, V verification, O operations, B breadth, X integrations.

## 1. Isolation and ownership

- [ ] **Make the `pkgs.local` dependency explicit.** These aspects use the `pkgs.local` overlay from `core.nixpkgs` (`modules/aspects/core/nixpkgs.nix`) without saying so:
  - `modules/aspects/apps/vicinae/default.nix`
  - `modules/aspects/apps/rift/default.nix`
  - `modules/aspects/apps/ai/t3code/default.nix`
  - `modules/aspects/apps/ai/parakeet-mlx.nix`
  - `modules/aspects/fonts/cultivar.nix`
  - `modules/aspects/macos/bennie.nix`
  - `modules/aspects/macos/pared.nix`
  - `modules/aspects/macos/file-handlers/default.nix`

  Options:
  - Use `self'.packages.<name>`, as `agenix.nix` already does, so the aspect has no overlay prerequisite.
  - Or have each aspect include `core.nixpkgs`.
  - Or move the overlay into `den.default`. [R/I]
- [ ] **Move the OpenCode/Zed integration out of gram.** Gram sets OpenCode environment variables (`modules/aspects/apps/gram/default.nix`). Put them in the opencode aspect, conditional on gram being present, or in a small `apps.ai.opencode.gram` nested aspect. [I]
- [ ] **Decouple opencode from fish.** Opencode writes fish completions unconditionally (`modules/aspects/apps/ai/opencode/default.nix`). Guard them with `lib.mkIf config.programs.fish.enable`, matching the pattern used elsewhere (`modules/aspects/apps/ghostty/default.nix`). [I]
- [ ] **Reconsider global `allowUnfree`.** `core.nixpkgs` turns it on for everything (`modules/aspects/core/nixpkgs.nix`). Den has an `unfree` battery for allowing specific packages per aspect. [I]
- [ ] **Decide what `macos.gitignore` owns.** It sets git ignores (`modules/aspects/macos/gitignore.nix`) without enabling git. That's fine as HM list merging, but decide whether it belongs under `apps.git` as a darwin-only nested aspect.

## 2. Settings and variation

- [ ] **Use the settings mirror or remove it.** It is wired for hosts and users (`modules/den/settings/settings.nix`), but no aspect declares `settings`. Good first users:
  - [ ] `macos.bennie` colours (`modules/aspects/macos/bennie.nix`, existing TODO).
  - [ ] opencode `model` (`modules/aspects/apps/ai/opencode/default.nix`).
  - [ ] the parakeet model choice (`modules/aspects/apps/ai/parakeet-mlx.nix`).
  - [ ] gram/Zed as the `EDITOR` choice (`modules/aspects/apps/gram/default.nix`). Should whichever editor aspect is selected own `EDITOR`?
- [ ] **Consider deriving `home.flakeDirectory`** from a user schema field. `home.privateDirectory` now defaults from it, so a different checkout location is a single override, but it's still per-user HM config rather than schema data (`modules/den/defaults.nix`).
- [ ] **Fix the "TOOD" typo** (`modules/aspects/macos/bennie.nix`).

## 3. Data flow (den quirks, pipes, policies)

- [ ] **Validate `file-types` record shapes.** Records are untyped (an `app` plus three lists). Validate the shape in one place, where the aspect reads it, and throw with the aspect name.
- [ ] **Add a `models` quirk key for parakeet.** Let aspects request HF models, and have one consumer build a shared `HF_HUB_CACHE` (existing TODO: `modules/aspects/apps/ai/parakeet-mlx.nix`).
- [ ] **Add an `agent-instructions` quirk key.** `AGENTS.md` is linked only into opencode (`modules/aspects/apps/ai/opencode/default.nix`). The same idea would serve other agents.
- [ ] **Turn `git.ignores` into a quirk key or shared list.** Ignore contributions currently come from both direnv and macOS (`modules/aspects/apps/shell/direnv.nix`, `modules/aspects/macos/gitignore.nix`). This works through HM list merging today; only change it if jj should get the same ignores.
- [ ] **Have jj share git's ignores** (`modules/aspects/apps/jj.nix`).
- [ ] **Consider `pipe.collect` for identity** if you ever want per-host identities (e.g. a work identity on a work host). `single-identity` already gives explicit missing/duplicate semantics. Document that the throw is the intended contract.

## 4. Platform boundaries

- [ ] **Move or guard gram's macOS-only parts.** `daniel` includes gram on every host (including `rose-linux`), but it uses a `~/Library/Application Support` path (`modules/aspects/apps/gram/default.nix`). [P]
- [ ] **Guard `macos.dock-apps` and `macos.file-handlers`.** They write `targets.darwin.*` and run dutix. Make them no-ops, or throw clearly, on non-darwin hosts (`modules/aspects/macos/dock-apps.nix`, `modules/aspects/macos/file-handlers/default.nix`).
- [ ] **Fix `hostname`'s NixOS arm,** now that there are NixOS hosts:
  - `machine-info` gets a leading tab inside the `''` string (`modules/aspects/core/hostname.nix`).
  - `hostId` is derived from the hostname. That's fine, but it changes if the host is renamed, which matters for ZFS imports.

## 5. Reuse and library extraction

- [ ] **Package the strongest units for others:**
  - `core.home-symlinks`: grade A.
  - darwin define-user parity (`core.define-user`): grade A, needs the `uid` schema option from `modules/den/schema/user.nix`.
  - `core.hostname` pretty name: grade A.
  - `macos.file-handlers`: grade B.
  - `macos.dock-apps`: grade B.
  - `secrets.agenix` (post-quantum): grade B.

  When you want to share them, move them into an exported den namespace (`inputs.den.namespace "garden" true`). They're too specific to this setup to send upstream to den.
- [ ] **Make `file-handlers` self-contained.** Take dutix as an argument, or use `self'.packages.dutix`, instead of `pkgs.local.dutix` (`modules/aspects/macos/file-handlers/default.nix`).
- [ ] **Return to upstream `agenix-rekey`.** It points at the `github:dnlzro/agenix-rekey` fork for a macOS `generate` fix; re-submit oddlama/agenix-rekey#145 (existing TODO: `modules/aspects/secrets/agenix.nix`).
- [ ] **Track the `age-plugin-fido2prf-fixed` patches** (existing TODO: `pkgs/by-name/age-plugin-fido2prf-fixed/package.nix`).
- [ ] **Add an in-tree consumer for each shareable aspect,** e.g. a `templates/` or `examples/` flake that uses `home-symlinks` + `file-handlers` on a dummy user.

## 6. Documentation

- [ ] **Write a `README.md`.** Cover:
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
  - [ ] what `pleasance` is and what happens when it's missing.
- [ ] **Add a `notes/` index,** or link each note from the README.
- [ ] **Add a one-line header to each aspect file** naming its concern (only a few have one, e.g. `modules/aspects/macos/link-apps.nix`).
- [ ] **List the aspects that carry a `description` in one place.** `core.define-user`, `core.hostname`, `core.home-symlinks`, `secrets.*`, `macos.dock-apps` and `macos.file-handlers` already have one; list them in the README.

## 7. Verification and CI

- [ ] **Add more flake `checks`:**
  - [ ] Negative test: two `identity` quirks on one user throw (`modules/den/quirks/identity.nix`).
  - [ ] `file-handlers` keeps the first app for a duplicate type, and throws on a missing `app` or an unknown key.
  - [ ] `mkSymlink` throws for paths outside the flake (`modules/aspects/core/home-symlinks.nix`).
  - [ ] Every `mkSymlink` target exists in the source tree. This would have caught the gram and opencode bugs. It is cheap at eval time: `builtins.pathExists` on the path literal.
  - [ ] Strict schema: an undeclared host or user attribute fails.
  - [ ] Optionally, nix-unit for the helpers (`toPrettyName`, `toHandlers`).
- [ ] **Run `nix flake check` on every push,** not just in the daily `update` job (`modules/meta/ci`).
- [ ] **Build darwin hosts before the update job commits.** `nix flake check` only evaluates them, so an update that evaluates but doesn't build (a broken nixpkgs bump, a bad package hash) still lands on main, and only fails at rose's nightly upgrade. GitHub's macOS runners cost 10× minutes on a private repo, so add a self-hosted macOS runner, and have `update`'s `verify` build `darwinConfigurations.*.config.system.build.toplevel` on it (`pkgs/by-name/update/script.bash`, `modules/meta/ci/default.nix`).
- [ ] **Add pedantix to treefmt** (existing TODO: `modules/meta/treefmt.nix`).

## 8. Operations

- [ ] **Consider a commit signing identity** (SSH or age) as a field of each `identity` quirk.
- [ ] **Drop comin's nix-darwin fixes once upstream has them.** rose deploys with comin (`core.comin`). Until upstream catches up, `core.comin` carries fixes for nix-darwin (each checked: patches apply and build on rose, comin's tests pass, and the workaround was tested with throwaway launchd agents):
  - [ ] [nlewo/comin#239](https://github.com/nlewo/comin/pull/239) (`patches/darwin-activate-user.patch`): every deploy fails on current nix-darwin, which no longer builds `activate-user`.
  - [ ] [nlewo/comin#232](https://github.com/nlewo/comin/pull/232) (`patches/darwin-system-profile.patch`): comin doesn't set the system profile, so a reboot comes back on the last manual switch.
  - [ ] [nlewo/comin#231](https://github.com/nlewo/comin/pull/231): when a deployment changes comin's own plist, activation unloads comin and dies with it. Worked around with `AbandonProcessGroup` and redirecting activation output (see the comment in `core.comin`); remove both once this is merged.

  Each patch is skipped automatically once upstream has it. If upstream merges a different fix instead, building comin fails at the patch step; delete that patch then.

## 9. Breadth (the app layer)

- [ ] **Give fish real config:** abbreviations, functions, plugins (`modules/aspects/apps/shell/fish.nix`).
- [ ] **Fill in `starship.toml`.** It's currently just the `$schema` line (`modules/aspects/apps/shell/starship/starship.toml`).
- [ ] **Add a multiplexer** (zellij or tmux) if you use one, or decide that Ghostty splits are enough.
- [ ] **Consider adding as aspects:** fzf, zoxide, bat, eza, ripgrep, atuin, ssh client config, 1Password/Bitwarden CLI, karabiner.
- [ ] **Add fonts as a proper unit.** Fonts are packages only (`modules/aspects/fonts/*.nix`). Consider a `fonts` aspect that also sets fontconfig/defaults, and consumers that reference the font (gram already uses `Cultivar` at `modules/aspects/apps/gram/settings.jsonc`, so include `fonts.cultivar` from gram). Unifora presumably comes from `pleasance`; guard it.

## 10. Existing TODOs in code (for completeness)

- [ ] Simplify the `aspectPath` wrapper (`modules/meta/_import-modules.nix`). Watch denful/den discussion #685 for a built-in.
- [ ] Use t3code's managed-policy for settings (`modules/aspects/apps/ai/t3code/default.nix`).
- [ ] Parakeet model quirk key and model updates (`modules/aspects/apps/ai/parakeet-mlx.nix`).
- [ ] Per-user bennie config (`modules/aspects/macos/bennie.nix`).
- [ ] Add pedantix (`modules/meta/treefmt.nix`).
- [ ] Drop the fido2prf patches once upstream fixes them (`pkgs/by-name/age-plugin-fido2prf-fixed/package.nix`).

## 11. Bigger ideas (optional)

- [ ] **Adopt den's `strict` aspect flake module** once it supports path-derived nested aspects, and remove the hand-rolled copy (`modules/den/schema/strict.nix`). Consider opening a den issue describing the conflict.
- [ ] **Introspection helpers,** e.g. a `hostHasAspect` helper or a den-diagram output, to see what each host actually selects.
- [ ] **A standalone `homes` entry for `daniel`** (`den.homes`), so the HM config is also usable on non-den machines (e.g. a work Mac without nix-darwin).
