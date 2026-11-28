`.compost/` is where I put old and unused config that still might be useful in the future. It should be revisited and cleared out regularly. If something has found a use, move it back into `modules/` and adapt it to the current config. If it's been sitting here a while with no plans for use, delete it.

## Contents

### `homebrew/`

**Added:** TODO

Homebrew installation managed by [nix-homebrew](https://github.com/zhaofengli/nix-homebrew). Mostly useful for apps that aren't in `nixpkgs` or that work better as casks. The current flake has no Homebrew; I've found that it's easy enough to package things myself (especially with AI).

### `is-admin.nix`

**Added:** TODO

Adds an `isAdmin` option to users declared by nix-darwin, so they can be automatically added to or removed from the macOS `admin` group.
