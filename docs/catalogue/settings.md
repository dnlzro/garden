<!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
<!-- Use `nix run .#write-files` to regenerate it. -->

# Settings

Every [setting](../../README.md#how-a-host-is-composed) that this flake's aspects declare. A Host setting goes under `den.hosts.<system>.<host>.settings`, and a User setting under `den.users.<user>.settings`, at the setting's path. Hosts and Users share one settings type, so whether a setting is a Host's or a User's comes from its aspect: whether it reads it from `host.settings` or `user.settings`.

This page is generated from the settings' declarations (see [`modules/meta/catalogue.nix`](../../modules/meta/catalogue.nix)), so edit those, not this. The [aspect catalogue](README.md) lists the aspects themselves.

| Setting | Set on | Default |
| ------- | ------ | ------- |
| [`apps.obsidian.vaultsDirectory`](#appsobsidianvaultsdirectory) | User | none, required |
| [`core.auto-reboot.time`](#coreauto-reboottime) | Host | none, required |
| [`core.comin.url`](#corecominurl) | Host | none, required |
| [`core.impermanence.trial`](#coreimpermanencetrial) | Host | `false` |
| [`core.nixbuild.systems`](#corenixbuildsystems) | Host | `[ "aarch64-linux" "x86_64-linux" ]` |
| [`core.oracle-cloud.bootVolumeGBs`](#coreoracle-cloudbootvolumegbs) | Host | `null` |
| [`core.oracle-cloud.memoryGBs`](#coreoracle-cloudmemorygbs) | Host | `2` |
| [`core.oracle-cloud.ocpus`](#coreoracle-cloudocpus) | Host | `1` |
| [`services.bookorbit.libraryDirectory`](#servicesbookorbitlibrarydirectory) | Host | `"/srv/books"` |
| [`services.bookorbit.port`](#servicesbookorbitport) | Host | `3000` |
| [`services.dawarich.port`](#servicesdawarichport) | Host | `3001` |
| [`services.pocket-id.port`](#servicespocket-idport) | Host | `1411` |
| [`services.readeck.port`](#servicesreadeckport) | Host | `8000` |

## `apps.obsidian.vaultsDirectory`

A User setting, from [`apps.obsidian`](../../modules/aspects/apps/obsidian/default.nix).

- Type: `null or string`
- Default: none, required
- Example: `"Documents/Obsidian"`

Directory that holds your Obsidian vaults, each directly inside it. A
relative path is relative to your home directory. Required for every
user who includes `apps.obsidian`.

## `core.auto-reboot.time`

A Host setting, from [`core.auto-reboot`](../../modules/aspects/core/auto-reboot/default.nix).

- Type: `null or string`
- Default: none, required
- Example: `"04:00 America/Toronto"`

A systemd calendar time (see `systemd.time(7)`). Leave an hour between
hosts that depend on each other, which is enough for one to fail every
try and go back. Required on every host that includes
`core.auto-reboot`.

## `core.comin.url`

A Host setting, from [`core.comin`](../../modules/aspects/core/comin/default.nix).

- Type: `null or string`
- Default: none, required
- Example: `"https://github.com/me/nix-config.git"`

URL of the Git repo that comin pulls this flake from. Required on every
host that includes `core.comin`.

## `core.impermanence.trial`

A Host setting, from [`core.impermanence`](../../modules/aspects/core/impermanence/default.nix).

- Type: `boolean`
- Default: `false`

Whether to set old roots aside instead of deleting them, and to give a
root shell on the console, without asking for a password, if booting
fails in the initrd. Turn it off once the host is known to keep
everything it needs. The next boot then deletes the old roots.

## `core.nixbuild.systems`

A Host setting, from [`core.nixbuild`](../../modules/aspects/core/nixbuild/default.nix).

- Type: `non-empty (list of (one of "aarch64-linux", "armv7l-linux", "i686-linux", "x86_64-linux"))`
- Default: `[ "aarch64-linux" "x86_64-linux" ]`

The systems whose builds go to nixbuild.net (see
https://docs.nixbuild.net/supported-systems/).

## `core.oracle-cloud.bootVolumeGBs`

A Host setting, from [`core.oracle-cloud`](../../modules/aspects/core/oracle-cloud.nix).

- Type: `null or (positive integer, meaning >0)`
- Default: `null`

Size of the boot volume in GB. If set, it must be at least 50. By
default, it's the size of Ubuntu's image (about 47 GB).

It only applies when the VM is created; OpenTofu ignores later
changes.

## `core.oracle-cloud.memoryGBs`

A Host setting, from [`core.oracle-cloud`](../../modules/aspects/core/oracle-cloud.nix).

- Type: `positive integer, meaning >0`
- Default: `2`

Memory in GB, between 1 and 64 per OCPU.

## `core.oracle-cloud.ocpus`

A Host setting, from [`core.oracle-cloud`](../../modules/aspects/core/oracle-cloud.nix).

- Type: `positive integer, meaning >0`
- Default: `1`

Number of OCPUs (Ampere cores).

## `services.bookorbit.libraryDirectory`

A Host setting, from [`services.bookorbit`](../../modules/aspects/services/bookorbit/default.nix).

- Type: `string matching the pattern /.*`
- Default: `"/srv/books"`

Absolute path of the folder BookOrbit reads your books from.

## `services.bookorbit.port`

A Host setting, from [`services.bookorbit`](../../modules/aspects/services/bookorbit/default.nix).

- Type: `16 bit unsigned integer; between 0 and 65535 (both inclusive)`
- Default: `3000`

Port BookOrbit listens on. Pangolin serves it from this port too.

## `services.dawarich.port`

A Host setting, from [`services.dawarich`](../../modules/aspects/services/dawarich/default.nix).

- Type: `16 bit unsigned integer; between 0 and 65535 (both inclusive)`
- Default: `3001`

Port Dawarich listens on, on 127.0.0.1. Pangolin serves it from this
port too.

## `services.pocket-id.port`

A Host setting, from [`services.pocket-id`](../../modules/aspects/services/pocket-id/default.nix).

- Type: `16 bit unsigned integer; between 0 and 65535 (both inclusive)`
- Default: `1411`

Port Pocket ID listens on, on 127.0.0.1. Pangolin serves it from this
port too.

## `services.readeck.port`

A Host setting, from [`services.readeck`](../../modules/aspects/services/readeck/default.nix).

- Type: `16 bit unsigned integer; between 0 and 65535 (both inclusive)`
- Default: `8000`

Port Readeck listens on, on 127.0.0.1. Pangolin serves it from this
port too.
