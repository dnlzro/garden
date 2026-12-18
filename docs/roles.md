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

_See [modules/aspects/roles](../modules/aspects/roles)._
