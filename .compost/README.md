This is where old config goes when it isn't in use now, but might still be useful in the future.

The compost heap should not grow forever. Revist it regularly. If something has found a use, move it back into `modules/` and adapt it. If it's been sitting here a while with no plans for it, delete it.

### `homebrew/`

Homebrew managed through [nix-homebrew](https://github.com/zhaofengli/nix-homebrew), for apps that aren't in nixpkgs or work better as casks. The current flake has no Homebrew.

- `default.nix`: sets up nix-homebrew and `homebrew` (removes anything not declared, upgrades on switch). It also adds a `homebrew` class so other aspects can add their own brews and casks.
- `user-group.nix`: a dedicated `homebrew` user and group (uid/gid 420) that owns the installation, with passwordless `sudo` for it. This keeps Homebrew out of your own account.
- `unquarantine/`: removes the quarantine flag from cask apps after each install or upgrade, so Gatekeeper doesn't prompt every time one opens. It also adds a fish `brew` wrapper that runs commands as the `homebrew` user.

Needs the `nix-homebrew` flake input.

### `is-admin.nix`

Adds an `isAdmin` option to nix-darwin users, which adds them to or removes them from the macOS `admin` group on switch. Right now admin rights aren't declared anywhere, so they depend on however the account was first set up. The old `rose` host set `isAdmin = true` for `daniel`.
