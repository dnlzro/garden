# Settings for values that don't vary yet

This flake doesn't turn a hard-coded value into a setting, option or schema field until a second value actually exists, such as another user wanting different colours or another host needing a different path.

## Why this is out of scope

A setting nobody sets is extra code to read and keep working through Den and Home Manager updates, for no change in behaviour. And adding one later is cheap, with tools the flake already uses:

- **Home Manager options:** most values already live in one (e.g., `programs.opencode.settings.model`), so a host or user can override them, with `lib.mkForce` if the aspect doesn't use `lib.mkDefault`.
- **`lib.mkDefault`:** where a value is meant to be overridden, as with `home.flakeDirectory` in `modules/den/defaults.nix`.
- **Parametric aspects:** an aspect that takes arguments, like `(macos.dock-apps [ … ])`.
- **Den's aspect settings pattern:** for values that differ between hosts or users and are read from several places. A copy is on the compost heap (`.compost/settings/`).

So wait for the second value, then pick the lightest of these that fits.

## Prior requests

- [settings/02: Make `macos.bennie` colours configurable per user](../.scratch/settings/issues/02-bennie-colours-setting.md)
- [settings/03: Make the opencode model a setting](../.scratch/settings/issues/03-opencode-model-setting.md)
- [settings/04: Make the parakeet model choice a setting](../.scratch/settings/issues/04-parakeet-model-setting.md)
- [settings/06: Consider deriving `home.flakeDirectory` from a user schema field](../.scratch/settings/issues/06-derive-flake-directory-from-user-schema.md)
- [identity/02: Consider per-host identities](../.scratch/identity/issues/02-per-host-identities.md)
