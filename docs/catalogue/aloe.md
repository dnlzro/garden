<!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
<!-- Use `nix run .#write-files` to regenerate it. -->

# `aloe`

NixOS on `x86_64-linux`, with no Users. Its aspect is in [`modules/hosts/aloe`](../../modules/hosts/aloe/default.nix).

These are the aspects aloe gets, from its own aspect, its Roles, and the Default aspect. To see why it gets one, follow the route in the [README](../../README.md#how-a-hosts-aspects-are-chosen). The descriptions are in the [catalogue](README.md).

| Aspect | What it's for |
| ------ | ------------- |
| [`apps.dix`](../../modules/aspects/apps/dix.nix) | Let `nh os switch --target-host` show a package diff for this host. When the host's current system isn't in the local Nix store, nh runs dix on the host to read it. |
| [`core.auto-reboot`](../../modules/aspects/core/auto-reboot/default.nix) | Reboots a server overnight when a deployment needs it, and goes back to the last generation that worked if the new one doesn't. |
| [`core.checkouts`](../../modules/aspects/core/checkouts.nix) | Clone repos into place, if they aren't there yet: |
| [`core.comin`](../../modules/aspects/core/comin/default.nix) | Pull-based deploys with comin (https://github.com/nlewo/comin). |
| [`core.define-user`](../../modules/aspects/core/define-user.nix) | Den's define-user battery, plus parity on nix-darwin, where users would otherwise get no home directory and stay hidden. Each user on a darwin host needs an explicit `uid`. |
| [`core.facter`](../../modules/aspects/core/facter.nix) | Hardware detection on NixOS, from the host's nixos-facter report (see `host.facterReport`). `install-host` writes the report when it installs the host; until then, there's nothing to load. |
| [`core.github-known-hosts`](../../modules/aspects/core/github-known-hosts.nix) | Trust GitHub's SSH host keys (see garden.githubHostKeys), so fetching from GitHub over SSH never stops at a prompt about an unknown host. |
| [`core.home-symlinks`](../../modules/aspects/core/home-symlinks.nix) | Link dotfiles to their copies in your local flake checkout, like GNU Stow, so you can edit them without a rebuild. |
| [`core.hostname`](../../modules/aspects/core/hostname.nix) | Den's hostname battery, plus a formatted display name and a NixOS `networking.hostId` derived from the hostname. |
| [`core.iets`](../../modules/aspects/core/iets.nix) | iets (https://github.com/numtide/iets), a faster Nix evaluator. It stands in for `nix`, `nix-build`, `nix-shell`, and `nix-instantiate`, and hands whatever it doesn't support to the real Nix, which still runs the daemon. |
| [`core.mdns`](../../modules/aspects/core/mdns.nix) | Make a NixOS host reachable as `<hostname>.local` on the LAN, and let it resolve other hosts' `.local` names. |
| [`core.nix`](../../modules/aspects/core/nix.nix) | Turns on flakes, and adds numtide's cache (`https://cache.numtide.com`) as a substituter, so packages from llm-agents don't have to be built. |
| [`core.nixpkgs`](../../modules/aspects/core/nixpkgs.nix) | Applies this flake's overlays to nixpkgs on every host, and has Home Manager use the host's nixpkgs instead of its own. |
| [`core.pleasance-key`](../../modules/aspects/core/pleasance-key/default.nix) | A read-only deploy key for pleasance (see docs/pleasance.md), so that root can fetch it on any host (e.g., for `sudo nixos-rebuild`, or comin). Users still fetch it with their own SSH keys. |
| [`core.sshd`](../../modules/aspects/core/sshd.nix) | Runs an SSH server on NixOS hosts, with password logins turned off. You log in as `root`, with the SSH key of any user in this flake. When the host runs Newt, you can also reach it through Pangolin. |
| [`core.xdg`](../../modules/aspects/core/xdg.nix) | Keep app-owned files in the XDG base directories instead of in dotfiles scattered across the home directory. |
| [`core.zram`](../../modules/aspects/core/zram.nix) | In-RAM compressed swap (`lz4`, up to 100% of RAM, capped at 8 GiB), with virtual memory tuned for swap that lives in RAM. Don't combine with a disk swapfile. |
| [`macos.launchd-env`](../../modules/aspects/macos/launchd-env.nix) | Sets environment variables in your launchd session, so GUI apps launched from Finder, Spotlight, or the Dock see them. Your shell environment doesn't reach those apps. |
| [`roles.base`](../../modules/aspects/roles/base.nix) | The Base role, which nearly every host includes: Nix's own settings, a faster evaluator (iets), nixpkgs with this flake's overlays, and hardware detection on NixOS. |
| [`roles.server`](../../modules/aspects/roles/server.nix) | A headless NixOS machine that you reach over SSH. It deploys itself from this flake's main branch, reboots overnight when a deployment needs it, and lets `nh` show package diffs when you deploy to it by hand. |
| [`secrets.agenix.hosts`](../../modules/aspects/secrets/agenix.nix) | The part of `secrets.agenix` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`secrets.ssh-keys.fleet`](../../modules/aspects/secrets/ssh-keys/fleet.nix) | SSH trust across the fleet: the Den attributes that hosts and users emit their public SSH keys under, and the policies that collect them from every host and user. |
| [`secrets.ssh-keys.hosts`](../../modules/aspects/secrets/ssh-keys/default.nix) | The part of `secrets.ssh-keys` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`services.bookorbit`](../../modules/aspects/services/bookorbit/default.nix) | Runs BookOrbit, a library and reader for ebooks, PDFs, audiobooks, and comics. Put your books in `/srv/books` on its host. It's served at `garden.domains.anonymous.bookorbit` through Pangolin, or on port 3000 of the host when neither Newt nor Pangolin runs there. The host's `services.bookorbit.libraryDirectory` and `services.bookorbit.port` settings change the folder and the port. |
| [`services.corten-matrix`](../../modules/aspects/services/corten-matrix/default.nix) | Corten-Matrix (https://corten-matrix.com), a Matrix to iMessage bridge. The README.md beside this aspect has the setup steps and fixes for common problems. |
| [`services.dawarich`](../../modules/aspects/services/dawarich/default.nix) | Runs Dawarich, a location-tracking app, on `127.0.0.1` (default port 3001; change it with `services.dawarich.port`). Pangolin serves it at `garden.domains.anonymous.dawarich`, keeping it private except for shared location links. |
| [`services.newt`](../../modules/aspects/services/newt/default.nix) | Runs Newt, which joins this host to Pangolin as a site, so Pangolin can reach the services the host lists in `pangolin-resources`. |
| [`services.readeck`](../../modules/aspects/services/readeck/default.nix) | Runs Readeck, a read-later and bookmark manager, on `127.0.0.1` (default port 8000; change it with `services.readeck.port`). Pangolin serves it privately at `garden.domains.anonymous.readeck`. |
