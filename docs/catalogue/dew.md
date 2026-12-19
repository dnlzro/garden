<!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
<!-- Use `nix run .#write-files` to regenerate it. -->

# `dew`

NixOS on `aarch64-linux`, with no Users. Its aspect is in [`modules/hosts/dew`](../../modules/hosts/dew/default.nix).

These are the aspects dew gets, from its own aspect, its Roles, and the Default aspect. To see why it gets one, follow the route in the [README](../../README.md#how-a-hosts-aspects-are-chosen). The descriptions are in the [catalogue](README.md).

| Aspect | What it's for |
| ------ | ------------- |
| [`apps.dix`](../../modules/aspects/apps/dix.nix) | Let `nh os switch --target-host` show a package diff for this host. When the host's current system isn't in the local Nix store, nh runs dix on the host to read it. |
| [`core.comin`](../../modules/aspects/core/comin/default.nix) | Pull-based deploys with comin (https://github.com/nlewo/comin). |
| [`core.define-user`](../../modules/aspects/core/define-user.nix) | Den's define-user battery, plus parity on nix-darwin, where users would otherwise get no home directory and stay hidden. Each user on a darwin host needs an explicit `uid`. |
| [`core.facter`](../../modules/aspects/core/facter.nix) | Hardware detection on NixOS, from the host's nixos-facter report (see `host.facterReport`). `install-host` writes the report when it installs the host; until then, there's nothing to load. |
| [`core.github-known-hosts`](../../modules/aspects/core/github-known-hosts.nix) | Trust GitHub's SSH host keys (see garden.githubHostKeys), so fetching from GitHub over SSH never stops at a prompt about an unknown host. |
| [`core.hostname`](../../modules/aspects/core/hostname.nix) | Den's hostname battery, plus a formatted display name and a NixOS `networking.hostId` derived from the hostname. |
| [`core.nix`](../../modules/aspects/core/nix.nix) | Turns on flakes, and lets any user add numtide's cache (`https://cache.numtide.com`) as a substituter. Nix doesn't use the cache unless you or a flake's `nixConfig` adds it. |
| [`core.nixpkgs`](../../modules/aspects/core/nixpkgs.nix) | Applies this flake's overlays to nixpkgs on every host, and has Home Manager use the host's nixpkgs instead of its own. |
| [`core.oracle-cloud`](../../modules/aspects/core/oracle-cloud.nix) | Configure a NixOS host for its Oracle Cloud VM. `provision-oracle-cloud` creates a VM for every host that includes this aspect. |
| [`core.pleasance-key`](../../modules/aspects/core/pleasance-key/default.nix) | A read-only deploy key for pleasance (see docs/pleasance.md), so that root can fetch it on any host (e.g., for `sudo nixos-rebuild`, or comin). Users still fetch it with their own SSH keys. |
| [`core.sshd`](../../modules/aspects/core/sshd.nix) | Runs an SSH server on NixOS hosts, with password logins turned off. You log in as `root`, with the SSH key of any user in this flake. When the host runs Newt, you can also reach it through Pangolin. |
| [`core.xdg`](../../modules/aspects/core/xdg.nix) | Keep app-owned files in the XDG base directories instead of in dotfiles scattered across the home directory. |
| [`roles.base`](../../modules/aspects/roles/base.nix) | The Base role, which nearly every host includes: Nix's own settings, nixpkgs with this flake's overlays, and hardware detection on NixOS. |
| [`roles.server`](../../modules/aspects/roles/server.nix) | A headless NixOS machine that you reach over SSH. It deploys itself from this flake's main branch, and lets `nh` show package diffs when you deploy to it by hand. |
| [`secrets.agenix.hosts`](../../modules/aspects/secrets/agenix.nix) | The part of `secrets.agenix` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`secrets.ssh-keys.fleet`](../../modules/aspects/secrets/ssh-keys/fleet.nix) | SSH trust across the fleet: the Den attributes that hosts and users emit their public SSH keys under, and the policies that collect them from every host and user. |
| [`secrets.ssh-keys.hosts`](../../modules/aspects/secrets/ssh-keys/default.nix) | The part of `secrets.ssh-keys` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`seeds.checkouts`](../../modules/aspects/seeds/checkouts.nix) | Clone repos into place, if they aren't there yet. |
| [`seeds.home-symlinks`](../../modules/aspects/seeds/home-symlinks.nix) | Link dotfiles to their copies in your local flake checkout, like GNU Stow, so you can edit them without a rebuild. |
| [`seeds.launchd-env`](../../modules/aspects/seeds/launchd-env.nix) | Sets environment variables in your launchd session, so GUI apps launched from Finder, Spotlight, or the Dock see them. Your shell environment doesn't reach those apps. |
| [`services.pangolin`](../../modules/aspects/services/pangolin/default.nix) | Runs Pangolin, with Traefik in front of it and a wildcard certificate for `garden.domains.anonymous`. It serves the sites, clients, and resources that `services.pangolin.fleet` gathers from the fleet. |
| [`services.pangolin.fleet`](../../modules/aspects/services/pangolin/fleet.nix) | What Pangolin's host gathers from the rest of the fleet: the Den attributes that hosts emit for Pangolin, and the policies that collect them from the hosts that belong to it (see the `pangolin` host option). |
| [`services.pocket-id`](../../modules/aspects/services/pocket-id/default.nix) | Runs Pocket ID, which signs you in to other services with a passkey. Services on any host add themselves as clients through `pocket-id-clients`. |
