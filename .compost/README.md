`.compost/` is where I put old and unused config that still might be useful in the future. It should be revisited and cleared out regularly. If something has found a use, move it back into `modules/` and adapt it to the current config. If it's been sitting here a while with no plans for use, delete it.

## Contents

### `homebrew/`

**Added:** TODO

Homebrew installation managed by [nix-homebrew](https://github.com/zhaofengli/nix-homebrew). Mostly useful for apps that aren't in `nixpkgs` or that work better as casks. The current flake has no Homebrew; I've found that it's easy enough to package things myself (especially with AI).

### `is-admin.nix`

**Added:** TODO

Adds an `isAdmin` option to users declared by nix-darwin, so they can be automatically added to or removed from the macOS `admin` group.

### `settings/`

Typed per-aspect settings, from Den's [aspect settings](https://den.denful.dev/guides/aspect-settings/) pattern. An aspect declares `settings` options, and each host or user sets them at `host.settings.<aspect path>.*` (or `user.settings`). No aspect ever declared any, since Home Manager options and parametric aspects have covered every case so far.

- `settings.nix`: reserves the `settings` key and adds a `settings` option to the host and user schemas.
- `_settings-type.nix`: walks `den.aspects` and builds that option's type, Den's guide code with comments.

It might be worth bringing back when a value differs between hosts or users and is read from several places (e.g., both NixOS and Home Manager config, or a policy). Before adding it back in, check it against Den's guide first.
