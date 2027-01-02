`.compost/` is where I put old and unused config that still might be useful in the future. It should be revisited and cleared out regularly. If something has found a use, move it back into `modules/` and adapt it to the current config. If it's been sitting here a while with no plans for use, delete it.

## Contents

### `foot`

**Added:** 2027-01-01

Foot, a lightweight Wayland terminal, running in server mode. Ghostty replaced it.

**Why keep it:** To go back if Ghostty doesn't work out. The `core.dark-mode` aspect also used to run `pkill -USR1 -x foot` (dark) or `pkill -USR2 -x foot` (light) so Foot would switch themes.

### `is-admin.nix`

**Added:** 2026-11-14

Adds an `isAdmin` option to users declared by nix-darwin, so they can be automatically added to or removed from the macOS `admin` group.

**Why keep it:** nix-darwin can't add or remove one user from `admin`. It has no per-user group option, and `users.groups.<name>.members` only works for groups in `users.knownGroups`, where it overwrites the whole member list and isn't meant for system groups like `admin`. It'll be wanted as soon as a Mac has a second, non-admin user.
