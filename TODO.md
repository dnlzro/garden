# TODO

Suggestions from a static audit of commit `8c45267` ([den configuration audit rubric](https://den-showcase.json64.dev/score-your-config/#the-prompt)). Nothing here was evaluated or built, so items marked _(verify)_ are hypotheses to confirm with `nix eval` before acting.

Paths are relative to the repo root. The bracketed tag says which audit category an item would move: D data flow, I isolation, S settings, R reuse, P platform, L docs, V verification, O operations, B breadth, X integrations.

## 1. Wiring and selection: most of the config isn't reached

`rose` → `roles.default` selects only `core.nix`, `core.nixpkgs` and five `macos.*` aspects (`modules/aspects/roles/default.nix`). Every `apps.*` and `fonts.*` aspect, plus `macos.bennie`, is defined but never selected.

- [ ] **Decide what each host and user should get, then include it.**
  - Machine-level things go in a role.
  - Personal tools go in `den.aspects.daniel.includes` (`modules/users/daniel/default.nix`), since they are user-scoped HM config.
- [ ] **Consider splitting roles,** e.g. `roles.default` (baseline), `roles.workstation` (GUI apps), `roles.dev` (git, jj, direnv, editor, shell). Include-only roles keep presence decisions in one place (`notes/roles.md`).
- [ ] **Include `macos.bennie` or delete it** (`modules/aspects/macos/bennie.nix`). It was added with the other `macos.*` aspects but left out of the role.
- [ ] **Wire `home-symlinks`.** Nothing includes `den.batteries.home-symlinks`, yet eight aspects call `config.lib.file.mkRelativeSymlink`:
  - `modules/aspects/apps/ghostty/default.nix`
  - `modules/aspects/apps/gram/default.nix`
  - `modules/aspects/apps/obsidian/default.nix`
  - `modules/aspects/apps/ai/opencode/default.nix`
  - `modules/aspects/apps/shell/starship/default.nix`
  - `modules/aspects/apps/ai/t3code/default.nix`
  - `modules/aspects/apps/vicinae/default.nix`

  Choose one fix:
  - [ ] (preferred) Each of those aspects adds `includes = [ den.batteries.home-symlinks ]`, so it owns its prerequisite and stays portable. [I]
  - [ ] Or add it to `den.aspects.daniel.includes`, or to `den.default.includes` as the battery's own doc suggests (`modules/den/batteries/home-symlinks.nix`).
- [ ] **Make the `identity` quirk live.** Once git and jj are selected, the quirk + `single-identity` pipe gets a real consumer (`modules/den/quirks/identity.nix`, `modules/aspects/apps/git.nix`, `modules/aspects/apps/jj.nix`). _(verify)_ Confirm that the user-scoped quirk value reaches git's HM module whether git is included from the user aspect or from a host role through `host-aspects`.
- [ ] **Use the selector batteries.** `dock-apps` and `file-handlers` are defined but never instantiated. Add for example `(den.batteries.file-handlers [ den.aspects.apps.gram ])` and a `dock-apps` call to `daniel`'s includes.

## 2. Isolation and ownership

- [ ] **Make the `pkgs.local` dependency explicit.** These aspects use the `pkgs.local` overlay from `core.nixpkgs` (`modules/aspects/core/nixpkgs.nix`) without saying so:
  - `modules/aspects/apps/vicinae/default.nix`
  - `modules/aspects/apps/ai/t3code/default.nix`
  - `modules/aspects/apps/ai/parakeet-mlx.nix`
  - `modules/aspects/fonts/cultivar.nix`
  - `modules/aspects/macos/bennie.nix`
  - `modules/den/batteries/darwin/file-handlers/default.nix`

  Options:
  - Use `self'.packages.<name>`, as `agenix.nix` already does, so the aspect has no overlay prerequisite.
  - Or have each aspect include `core.nixpkgs`.
  - Or move the overlay into `den.default`. [R/I]
- [ ] **Move the OpenCode/Zed integration out of gram.** Gram sets OpenCode environment variables (`modules/aspects/apps/gram/default.nix`). Put them in the opencode aspect, conditional on gram being present, or in a small `apps.ai.opencode.gram` sub-aspect. [I]
- [ ] **Decouple opencode from fish.** Opencode writes fish completions unconditionally (`modules/aspects/apps/ai/opencode/default.nix`). Guard them with `lib.mkIf config.programs.fish.enable`, matching the pattern used elsewhere (`modules/aspects/apps/ghostty/default.nix`). [I]
- [ ] **Isolate the `pared` workaround.** `targets.darwin.defaults."com.apple.MobileSMS" = mkForce { }` touches an unrelated domain (`modules/aspects/macos/pared.nix`). Retest and remove it if possible (see the TODO comment beside it), or move it to a clearly named `macos.workarounds` aspect. [I]
- [ ] **Reconsider global `allowUnfree`.** `core.nixpkgs` turns it on for everything (`modules/aspects/core/nixpkgs.nix`). Den has an `unfree` battery for allowing specific packages per aspect. [I]
- [ ] **Decide what `macos.gitignore` owns.** It sets git ignores (`modules/aspects/macos/gitignore.nix`) without enabling git. That's fine as HM list merging, but decide whether it belongs under `apps.git` as a darwin-only sub-aspect.

## 3. Settings and variation

- [ ] **Use the settings mirror or remove it.** It is wired for hosts and users (`modules/den/settings/settings.nix`), but no aspect declares `settings`. Good first users:
  - [ ] `macos.bennie` colours (`modules/aspects/macos/bennie.nix`, existing TODO).
  - [ ] `apps.obsidian` vault list (`modules/aspects/apps/obsidian/default.nix`). This is also the only personal path inlined in a shared aspect. [S]
  - [ ] opencode `model` (`modules/aspects/apps/ai/opencode/default.nix`).
  - [ ] the parakeet model choice (`modules/aspects/apps/ai/parakeet-mlx.nix`).
  - [ ] gram/Zed as the `EDITOR` choice (`modules/aspects/apps/gram/default.nix`). Should whichever editor aspect is selected own `EDITOR`?
- [ ] **Fix the `reshape` comment typo** in `_settings-type.nix`: "or will `imports` be misread" should read "or `imports` will be misread" (`modules/den/settings/_settings-type.nix`).
- [ ] **Consider deriving `home.flakeDirectory`** from a user schema field, so a second user or checkout location doesn't need to override the `~/garden` default (`modules/den/batteries/home-symlinks.nix`).
- [ ] **Fix the "TOOD" typo** (`modules/aspects/macos/bennie.nix`).

## 4. Data flow (den quirks, pipes, policies)

- [ ] **Register `file-types` and `dock-apps` as quirks.** Today the batteries read raw, unregistered aspect keys through `_lib.collectQuirk` (`modules/den/batteries/_lib.nix`). Declare `den.quirks.file-types` and `den.quirks.dock-apps` with descriptions.
  - _(verify)_ Check that den doesn't already treat the unregistered `file-types` key as a nested aspect, which would make `a.${quirk}` return a wrapped aspect rather than your function.
  - Registering them also keeps the settings walker's `skipKey` correct (`modules/den/settings/_settings-type.nix`).
- [ ] **Validate quirk record shapes.** Quirk records are untyped (an `app` plus three lists). Validate the shape in one place, the battery's ingestion boundary, and throw with the aspect name.
- [ ] **Add a `models` quirk for parakeet.** Let aspects request HF models, and have one collector build a shared `HF_HUB_CACHE` (existing TODO: `modules/aspects/apps/ai/parakeet-mlx.nix`).
- [ ] **Add an `agent-skills` quirk.** Aspects emit skill directories, and each agent aspect (opencode, Claude Code, …) consumes them (existing TODO: `modules/aspects/apps/ai/skills/mattpocock.nix`). Also, `programs.opencode.skills` is set to a single path, so a second skills aspect would collide rather than merge. _(verify)_ the option type.
- [ ] **Add an `agent-instructions` quirk.** `AGENTS.md` is linked only into opencode (`modules/aspects/apps/ai/opencode/default.nix`). The same idea would serve other agents.
- [ ] **Turn `git.ignores` into a quirk or shared list.** Ignore contributions currently come from both direnv and macOS (`modules/aspects/apps/shell/direnv.nix`, `modules/aspects/macos/gitignore.nix`). This works through HM list merging today; only change it if jj should get the same ignores.
- [ ] **Have jj share git's ignores** (`modules/aspects/apps/jj.nix`).
- [ ] **Consider `pipe.collect` for identity** if you ever want per-host identities (e.g. a work identity on a work host). `single-identity` already gives explicit missing/duplicate semantics. Document that the throw is the intended contract.

## 5. Platform boundaries

- [ ] **Move or guard macOS-only aspects under `apps/`:**
  - `ghostty` uses `pkgs.ghostty-bin` (`modules/aspects/apps/ghostty/default.nix`).
  - `gram` uses a `~/Library/Application Support` path (`modules/aspects/apps/gram/default.nix`).
  - `vicinae` uses launchd and a `.app` (`modules/aspects/apps/vicinae/default.nix`).
  - `t3code` uses launchd and `/bin/launchctl` (`modules/aspects/apps/ai/t3code/default.nix`).
  - `parakeet-mlx` is Apple-Silicon-only.

  Either put the darwin-only parts in `macos.*` sub-aspects, or split by class key / platform. [P]
- [ ] **Guard the darwin selector batteries.** `dock-apps` and `file-handlers` write `targets.darwin.*` and run dutix. Make them no-ops, or throw clearly, on non-darwin hosts (`modules/den/batteries/darwin/dock-apps.nix`, `modules/den/batteries/darwin/file-handlers/default.nix`).
- [ ] **Decide whether `aarch64-linux` and `x86_64-linux` belong in `systems`** (`modules/meta/systems.nix`) while no Linux host exists. Keep them only if you want the packages and devshell on Linux.
- [ ] **Double-check `hostname`'s NixOS arm before adding a NixOS host:**
  - `machine-info` gets a leading tab inside the `''` string (`modules/den/batteries/hostname.nix`).
  - `hostId` is derived from the hostname. That's fine, but it changes if the host is renamed, which matters for ZFS imports.
- [ ] **Check that bennie's HM module can receive `host`.** _(verify)_ Den may not pass `host` as an HM module argument (`modules/aspects/macos/bennie.nix`). It isn't used anyway, so drop it.

## 6. Reuse and library extraction

- [ ] **Package the strongest units for others:**
  - `home-symlinks`: grade A.
  - darwin define-user parity: grade A, needs the `uid` schema option from `modules/den/schema/user.nix`.
  - `hostname` pretty name: grade A.
  - `file-handlers`: grade B.
  - `dock-apps`: grade B.
  - the PQ `agenix` battery: grade B.

  Options: a den namespace exported from this flake, or upstream PRs to den batteries. The darwin parity and the hostname pretty name look like good den upstream candidates.
- [ ] **Make `file-handlers` self-contained.** Take dutix as a battery argument, or use `self'.packages.dutix`, instead of `pkgs.local.dutix` (`modules/den/batteries/darwin/file-handlers/default.nix`).
- [ ] **Inline `_lib.nix` into each battery.** Only two batteries use it, and inlining makes each one a single-file drop-in (`modules/den/batteries/_lib.nix`). Alternatively, keep it and document it as a shared dependency.
- [ ] **Track the forks.** `agenix-rekey` points at `github:dnlzro/agenix-rekey` for a macOS `generate` fix (`modules/den/batteries/agenix.nix`). Link the upstream PR or issue, and plan to return to `oddlama/agenix-rekey`.
- [ ] **Track the `age-plugin-fido2prf-fixed` patches** (existing TODO: `pkgs/by-name/age-plugin-fido2prf-fixed/package.nix`).
- [ ] **Add an in-tree consumer for each battery,** e.g. a `templates/` or `examples/` flake that uses `home-symlinks` + `file-handlers` on a dummy user.

## 7. Documentation

- [ ] **Write a `README.md`.** Cover:
  - [ ] what the repo is (link `notes/gardening.md`);
  - [ ] the entry path: `flake.nix` → `outputs.nix` → `modules/` (meta / den / aspects / hosts / users);
  - [ ] how aspect names come from paths (`outputs.nix`), and why strict aspects are off (`modules/den/schema/strict.nix`);
  - [ ] how to add a host (including the darwin UID requirement and installing the agenix host key);
  - [ ] how to add a user (age identity generation, `identity` quirk);
  - [ ] how to add a feature aspect, and where to include it (role vs user);
  - [ ] how to add an input (`flake-file` + `inputs ? x` guards, `nix run .#write-flake`);
  - [ ] how to add a secret (point at the agenix battery description);
  - [ ] how to build and switch (e.g. `nh darwin switch .`);
  - [ ] what `pleasance` is and what happens when it's missing.
- [ ] **Add a `notes/` index,** or link each note from the README.
- [ ] **Add a one-line header to each aspect file** naming its concern (only a few have one, e.g. `modules/aspects/macos/link-apps.nix`).
- [ ] **Document each local battery in one place.** They already carry `description`s; consider a `notes/batteries.md` that lists them.
- [ ] **Fix the `apsectsDir` typo** (`outputs.nix`).

## 8. Verification and CI

- [ ] **Add flake `checks`.**
  - [ ] Eval: `darwinConfigurations.rose.config.system.build.toplevel.drvPath` evaluates.
  - [ ] Negative test: two `identity` values on one user throw (`modules/den/quirks/identity.nix`).
  - [ ] `file-handlers` keeps the first app for a duplicate type, and throws on a missing `app` or an unknown key.
  - [ ] `mkRelativeSymlink` throws for paths outside the flake (`modules/den/batteries/home-symlinks.nix`).
  - [ ] Every `mkRelativeSymlink` target exists in the source tree. This would have caught the gram and opencode bugs. It is cheap at eval time: `builtins.pathExists` on the path literal.
  - [ ] Strict schema: an undeclared host or user attribute fails.
  - [ ] Optionally, nix-unit for the battery helpers (`toPrettyName`, `toHandlers`).
- [ ] **Add CI** (GitHub Actions on a macOS runner, or a pre-push hook), running `nix flake check` plus `treefmt --fail-on-change`. Formatter-only CI earns nothing on its own; the checks above are what matter.
- [ ] **Flake-file drift check.** Fail if `flake.nix` differs from what `write-flake` would produce. Today `pleasance` is declared (`modules/meta/pleasance.nix`) but not in `flake.nix`. That may be intended, but make it explicit.
- [ ] **Add pedantix to treefmt** (existing TODO: `modules/meta/treefmt.nix`).
- [ ] **Format `macos.gitignore`.** `[".DS_Store" "._*"]` isn't nixfmt-strict style (`modules/aspects/macos/gitignore.nix`), which suggests the formatter hasn't been run since that commit.

## 9. Operations

- [ ] **Automate installing the host key** (existing TODO: `modules/den/batteries/agenix.nix`). For example:
  - a devshell command `install-host-key <host>` that wraps the "Installing a host's key" steps documented in `modules/den/batteries/agenix.nix`;
  - or a darwin activation script that checks for `/etc/agenix/identity` and prints the command when it's missing.
- [ ] **Add a bootstrap/switch command to the devshell** (`nh` is already there: `modules/meta/devshell.nix`). For example, `switch` → `nh darwin switch .`, with a first-run path that installs nix-darwin.
- [ ] **Generate deploy targets from `den.hosts`** once there's a second machine, rather than keeping a list by hand (deploy-rs or colmena nodes, or `nh` remote targets).
- [ ] **Put real secrets through the pipeline.** Today it only carries its own identity keys. Candidates: API tokens for opencode or Claude, SSH keys, git signing key.
- [ ] **Consider a commit signing identity** (SSH or age) as part of the `identity` quirk.
- [ ] **Host `pleasance` remotely** (private git over SSH) instead of `git+file:///Users/…` (existing TODO: `modules/meta/pleasance.nix`). Document the fallback when it's unavailable, e.g. `inputs ? pleasance` guards in every consumer.

## 10. Breadth (the app layer)

Once wired, these would count toward breadth. None of the 19 audited families is selected today.

- [ ] **Select fish as the login shell** (den `user-shell` battery) and give it real config: abbreviations, functions, plugins (`modules/aspects/apps/shell/fish.nix`).
- [ ] **Fill in `starship.toml`.** It's currently just the `$schema` line (`modules/aspects/apps/shell/starship/starship.toml`).
- [ ] **Select gram** (the editor).
- [ ] **Add a multiplexer** (zellij or tmux) if you use one, or decide that Ghostty splits are enough.
- [ ] **Consider adding as aspects:** fzf, zoxide, bat, eza, ripgrep, atuin, gh, ssh client config, 1Password/Bitwarden CLI, aerospace (window management), karabiner, raycast/vicinae hotkeys.
- [ ] **Add darwin system defaults aspects** (dock, finder, keyboard repeat, trackpad) under `macos/`.
- [ ] **Add fonts as a proper unit.** Fonts are packages only (`modules/aspects/fonts/*.nix`). Consider a `fonts` aspect that also sets fontconfig/defaults, and consumers that reference the font (gram already uses `Cultivar` at `modules/aspects/apps/gram/settings.jsonc`, so include `fonts.cultivar` from gram). Unifora presumably comes from `pleasance`; guard it.

## 11. Existing TODOs in code (for completeness)

- [ ] Simplify the `aspectPath` wrapper (`outputs.nix`). Watch denful/den discussion #685 for a built-in.
- [ ] Discover Obsidian vaults at runtime (`modules/aspects/apps/obsidian/default.nix`).
- [ ] Use t3code's managed-policy for settings (`modules/aspects/apps/ai/t3code/default.nix`).
- [ ] Parakeet model quirk and model updates (`modules/aspects/apps/ai/parakeet-mlx.nix`).
- [ ] Skills quirk for multiple agents (`modules/aspects/apps/ai/skills/mattpocock.nix`).
- [ ] Per-user bennie config (`modules/aspects/macos/bennie.nix`).
- [ ] Retest the pared MobileSMS override (`modules/aspects/macos/pared.nix`).
- [ ] Automate host key installation (`modules/den/batteries/agenix.nix`).
- [ ] Host `pleasance` remotely (`modules/meta/pleasance.nix`).
- [ ] Add pedantix (`modules/meta/treefmt.nix`).
- [ ] Drop the fido2prf patches once upstream fixes them (`pkgs/by-name/age-plugin-fido2prf-fixed/package.nix`).

## 12. Bigger ideas (optional)

- [ ] **Adopt den's `strict` aspect flake module** once it supports path-derived sub-aspects, and remove the hand-rolled copy (`modules/den/schema/strict.nix`). Consider opening a den issue describing the conflict.
- [ ] **Introspection helpers,** e.g. a `hostHasAspect` helper or a den-diagram output, to see what `rose` actually selects. This would have made the "nothing is selected" gap obvious.
- [ ] **A standalone `homes` entry for `daniel`** (`den.homes`), so the HM config is also usable on non-den machines (e.g. a work Mac without nix-darwin).
- [ ] **A NixOS or Linux host,** even a VM or microvm, to exercise the NixOS arms of `hostname` and `agenix` and the platform splits.
- [ ] **An `update-pkgs` CI job** (scheduled) using `pkgs/by-name/update-pkgs`, opening PRs for local package bumps.
