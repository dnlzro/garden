# Roles

A role is a named bundle of aspects describing what kind of machine a host is. Prefer roles over hand-picking aspects for each host, so shared configurations stay in one place.

Nearly every host includes `base`, though a host can opt out. Anything every host must have, with no opting out, belongs in `den.default` instead.

A role only includes other aspects. It has no class config of its own, so everything it does can be found (and reused) in the aspects it lists. A host file then reads as its roles, plus its own hardware and services.

| Role              | For                                     | Includes                                                                                                      |
| ----------------- | --------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| `base`            | Nearly every host                       | Nix settings, nixpkgs, and hardware facts                                                                     |
| `server`          | Headless NixOS hosts, like Aloe and Dew | Pull deploys (comin), an SSH server, and remote package diffs (dix)                                           |
| `mac-workstation` | Macs that someone sits at, like Rose    | Nightly pull deploys, macOS defaults, Touch ID for `sudo`, linked Home Manager apps, the wallpaper, and Pared |

Whether a host publishes itself over mDNS depends on its network, not its role, so `core.mdns` is included by each host on a LAN.

## Where to put aspects

- **What kind of machine a host is**: a role.
- **The host's own hardware and services**: the host aspect, in `modules/hosts/<host>`. Keep it to its roles plus machine-level aspects.
- **A user's choice on every host**: the user aspect, in `modules/users/<user>`.
- **A user's choice on one host only** (e.g., Daniel's Dock pins, default apps, and Mac apps on Rose): `den.aspects.<host>.<user>`, in `modules/users/<user>/<host>.nix`. Den adds it to the user's aspect on that host only.

Don't use `den.aspects."<user>@<host>"` for the last one: Den uses it _instead of_ the user aspect on that host, not as well.

Most macOS aspects in `mac-workstation` are Home Manager config, which reaches a user from the host only through the `host-aspects` battery. They're there because they set up the Mac itself, so every user on it gets them.

_See [modules/aspects/roles](../modules/aspects/roles) and [modules/users/daniel/rose.nix](../modules/users/daniel/rose.nix)._
