<!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
<!-- Use `nix run .#write-files` to regenerate it. -->

# Aspect catalogue

Every aspect in this flake, apart from the Hosts' and Users' own, with the first paragraph of its description. The full description is in the aspect's file. For which aspects each Host and User gets, see its page:

- [`aloe`](aloe.md)
- [`dew`](dew.md)
- [`rose`](rose.md)
- [`rose-linux`](rose-linux.md)

For the settings that aspects take from each Host or User, see [Settings](settings.md).

A few aspects read metadata from the aspects you give them, like the file types that an app can open. What each one reads, and its fields, are after its group's table.

This page is generated from the aspects' descriptions and the metadata's declarations (see [`modules/meta/catalogue.nix`](../../modules/meta/catalogue.nix)), so edit those, not this.

## `apps`

| Aspect | What it's for |
| ------ | ------------- |
| [`apps.aerospace`](../../modules/aspects/apps/aerospace/default.nix) | AeroSpace, a tiling window manager for macOS, started at sign-in. Its config is `aerospace.toml`, linked in place so you can edit it without a rebuild. |
| [`apps.ai.antigravity-cli`](../../modules/aspects/apps/ai/antigravity-cli.nix) | Antigravity CLI, Google's coding agent, from llm-agents. Run it as `agy`. Its global instructions are the `AGENTS.md` in this aspect's folder. It uses the MCP servers Home Manager knows about, and doesn't update itself. |
| [`apps.ai.claude-code`](../../modules/aspects/apps/ai/claude-code.nix) | Claude Code, Anthropic's coding agent, from llm-agents. Its global instructions are the `AGENTS.md` in this aspect's folder. It uses the MCP servers Home Manager knows about, and has its bundled skills, Claude.ai connectors, and commit attribution turned off. It brings Python, which Claude expects to have for editing files. |
| [`apps.ai.opencode`](../../modules/aspects/apps/ai/opencode/default.nix) | OpenCode, a coding agent, from llm-agents. It runs Anthropic models through Claude Code, uses the MCP servers Home Manager knows about, and doesn't update itself. With Gram, it can read the editor's state (see `integrations.gram-opencode`). |
| [`apps.ai.parakeet-mlx`](../../modules/aspects/apps/ai/parakeet-mlx.nix) | parakeet-mlx, for turning speech into text on Apple silicon, with Nvidia's Parakeet model built in, so it works offline. Run it as `pk`. |
| [`apps.ai.skills`](../../modules/aspects/apps/ai/skills/default.nix) | Install agent skills globally, from the packs that aspects produce under the `agent-skills` Den attribute. |
| [`apps.ai.skills.mattpocock`](../../modules/aspects/apps/ai/skills/mattpocock.nix) | Matt Pocock's engineering and productivity agent skills (`mattpocock/skills`). |
| [`apps.ai.t3code`](../../modules/aspects/apps/ai/t3code/default.nix) | T3 Code, a desktop app for coding agents, from llm-agents. It uses the agents that are already installed. Its settings are linked in place, and auto-updates and telemetry are turned off. It brings the fonts its settings name. Its frontend is swapped for t3code-web, which has editable diffs, when that's for the same version. |
| [`apps.browsers.ardia`](../../modules/aspects/apps/browsers/ardia/default.nix) | Ardia, a Chromium browser with a sidebar, uBlock Origin, and a CLI for agents, with its bookmarks, policies, and settings. It can be pinned to the Dock (see `macos.dock-apps`) and opened for web links (see `macos.file-handlers`). |
| [`apps.browsers.bookmarks`](../../modules/aspects/apps/browsers/bookmarks.nix) | The bookmarks that `apps.browsers.zen` and `apps.browsers.ardia` share. Both bring it. |
| [`apps.browsers.helium`](../../modules/aspects/apps/browsers/helium.nix) | Helium, a private Chromium browser. It can be pinned to the Dock (see `macos.dock-apps`) and opened for web links (see `macos.file-handlers`). |
| [`apps.browsers.zen`](../../modules/aspects/apps/browsers/zen/default.nix) | Zen, a Firefox browser, from its beta releases, with its add-ons, bookmarks, keyboard shortcuts, policies, and profiles. On macOS, the app is renamed to just "Zen". It can be pinned to the Dock (see `macos.dock-apps`) and opened for web links (see `macos.file-handlers`). |
| [`apps.comma`](../../modules/aspects/apps/comma.nix) | comma, which runs a program from nixpkgs without installing it, like `, cowsay hi`. It comes with a prebuilt nix-index database, so it doesn't have to index nixpkgs first, and `, -s` opens your own shell, even on macOS. |
| [`apps.dix`](../../modules/aspects/apps/dix.nix) | Let `nh os switch --target-host` show a package diff for this host. When the host's current system isn't in the local Nix store, nh runs dix on the host to read it. |
| [`apps.gh`](../../modules/aspects/apps/gh.nix) | GitHub's CLI, `gh`. |
| [`apps.ghostty`](../../modules/aspects/apps/ghostty/default.nix) | Ghostty, a terminal, with its config linked in place so you can edit it without a rebuild. It brings the fonts its config names. On Linux, it starts in the background at sign-in, so new windows open almost instantly, and it follows the system's dark and light mode. |
| [`apps.git`](../../modules/aspects/apps/git.nix) | Git, with your name and email from your `identity`, commits signed with your SSH key, and lazygit (as `lg`). On a Mac, it ignores Finder's `.DS_Store` files. |
| [`apps.gram`](../../modules/aspects/apps/gram/default.nix) | Gram, a code editor, set as your `EDITOR`. Its settings and keymap are linked in place, so you can edit them without a rebuild, and on a Mac, its data lives where it would on Linux. It brings the fonts its settings name, and works with OpenCode (see `integrations.gram-opencode`). |
| [`apps.iina`](../../modules/aspects/apps/iina.nix) | IINA, a video and audio player for macOS. It can open video and audio files (see `macos.file-handlers`). |
| [`apps.jj`](../../modules/aspects/apps/jj.nix) | Jujutsu (`jj`), a version-control tool that works on Git repos, with jjui. It uses your name and email from your `identity`, signs commits with your SSH key when you push them, and `jj push` runs the repo's pre-push hooks first. |
| [`apps.mole`](../../modules/aspects/apps/mole.nix) | Mole, for cleaning up and checking on a Mac from the terminal. |
| [`apps.mpv`](../../modules/aspects/apps/mpv.nix) | mpv, a video and audio player, with the ModernZ on-screen controls and thumbfast for seek-bar previews. |
| [`apps.nh`](../../modules/aspects/apps/nh.nix) | nh, a nicer front end for switching to a new configuration, pointed at your flake's checkout (`home.flakeDirectory`). |
| [`apps.niri`](../../modules/aspects/apps/niri/default.nix) | Niri, a scrollable-tiling Wayland compositor for NixOS, with its default key bindings. Its config is linked in place so you can edit it without a rebuild. |
| [`apps.nixpkgs-track`](../../modules/aspects/apps/nixpkgs-track.nix) | nixpkgs-track, which shows the branches a nixpkgs pull request has reached. It can also save a list of pull requests to check later. |
| [`apps.obsidian`](../../modules/aspects/apps/obsidian/default.nix) | Install Obsidian, with appearance and hotkeys shared by every vault directly under the directory in the user's `apps.obsidian.vaultsDirectory` setting (required). Each activation links every vault's `.obsidian/appearance.json` and `.obsidian/hotkeys.json` to the shared copies in `~/.config/obsidian-shared`, so a new vault gets them at the next switch. A vault that already has its own copy of a file keeps it, with a warning; move the file aside to use the shared one. |
| [`apps.pangolin`](../../modules/aspects/apps/pangolin.nix) | Pangolin's macOS client, installed into `/Applications/Nix Apps` so macOS allows its PacketTunnel system extension. |
| [`apps.python`](../../modules/aspects/apps/python.nix) | Python 3, as `python3` and `python`, with only the standard library. |
| [`apps.rift`](../../modules/aspects/apps/rift/default.nix) | Rift, a tiling window manager for macOS, started at sign-in, and restarted if it crashes. Its config is linked in place so you can edit it without a rebuild. |
| [`apps.shell.direnv`](../../modules/aspects/apps/shell/direnv.nix) | direnv, with nix-direnv, so a project's dev shell loads when you `cd` into it, and stays cached. It's quiet about it, and Git ignores `.envrc` and `.direnv`. |
| [`apps.shell.fish`](../../modules/aspects/apps/shell/fish.nix) | The fish shell, without its greeting. On NixOS, it translates system shell init scripts at build time with Babelfish instead of spawning bash on every launch. To make it your login shell, also include `den.batteries.user-shell "fish"`. |
| [`apps.shell.starship`](../../modules/aspects/apps/shell/starship/default.nix) | Starship, a shell prompt, with a transient prompt. Its config is linked in place so you can edit it without a rebuild. |
| [`apps.sonora`](../../modules/aspects/apps/sonora/default.nix) | Sonora, a music streaming app. Its settings are linked in place, so you can edit them without a rebuild, and it brings the font they name. |
| [`apps.thunderbird`](../../modules/aspects/apps/thunderbird/default.nix) | Thunderbird, for mail, calendars, and contacts, on Linux. Chat is turned off, and tasks are hidden. |
| [`apps.vicinae`](../../modules/aspects/apps/vicinae/default.nix) | Vicinae, a launcher, with its server started at sign-in. Its settings are linked in place, so you can edit them without a rebuild, and it brings the font and themes its settings name. The themes match the side bar in `apps.niri`. On macOS, its scripts are linked too. |
| [`apps.yt-dlp`](../../modules/aspects/apps/yt-dlp.nix) | yt-dlp, for downloading videos (as `yt`), with a plugin that gets past YouTube's bot checks. Downloads keep their metadata, chapters, and thumbnail, and never overwrite a file. |

## `core`

| Aspect | What it's for |
| ------ | ------------- |
| [`core.auto-reboot`](../../modules/aspects/core/auto-reboot/default.nix) | Reboots a server overnight when a deployment needs it, and goes back to the last generation that worked if the new one doesn't. |
| [`core.checkouts`](../../modules/aspects/core/checkouts.nix) | Clone repos into place, if they aren't there yet: |
| [`core.comin`](../../modules/aspects/core/comin/default.nix) | Pull-based deploys with comin (https://github.com/nlewo/comin). |
| [`core.comin.nightly`](../../modules/aspects/core/comin/nightly.nix) | Runs comin only overnight. Include it instead of core.comin on hosts that shouldn't fetch, evaluate, or switch while you're using them (i.e., interactive, graphical environments). |
| [`core.cursor`](../../modules/aspects/core/cursor.nix) | The macOS mouse cursor on Linux, at about the size it is on a Mac. |
| [`core.dark-mode`](../../modules/aspects/core/dark-mode.nix) | System-wide dark and light mode on Linux. darkman switches at sunrise and sunset in Toronto, wherever the machine is. It sets the GNOME colour scheme that the desktop portal reports, which GTK apps, Ghostty, Zen, and Niri's bar follow. |
| [`core.define-user`](../../modules/aspects/core/define-user.nix) | Den's define-user battery, plus parity on nix-darwin, where users would otherwise get no home directory and stay hidden. Each user on a darwin host needs an explicit `uid`. |
| [`core.facter`](../../modules/aspects/core/facter.nix) | Hardware detection on NixOS, from the host's nixos-facter report (see `host.facterReport`). `install-host` writes the report when it installs the host; until then, there's nothing to load. |
| [`core.fstrim`](../../modules/aspects/core/fstrim.nix) | Skips NixOS's weekly SSD TRIM while a laptop is running on battery. |
| [`core.github-known-hosts`](../../modules/aspects/core/github-known-hosts.nix) | Trust GitHub's SSH host keys (see garden.githubHostKeys), so fetching from GitHub over SSH never stops at a prompt about an unknown host. |
| [`core.home-symlinks`](../../modules/aspects/core/home-symlinks.nix) | Link dotfiles to their copies in your local flake checkout, like GNU Stow, so you can edit them without a rebuild. |
| [`core.hostname`](../../modules/aspects/core/hostname.nix) | Den's hostname battery, plus a formatted display name and a NixOS `networking.hostId` derived from the hostname. |
| [`core.iets`](../../modules/aspects/core/iets.nix) | iets (https://github.com/numtide/iets), a faster Nix evaluator. It stands in for `nix`, `nix-build`, `nix-shell`, and `nix-instantiate`, and hands whatever it doesn't support to the real Nix, which still runs the daemon. |
| [`core.impermanence`](../../modules/aspects/core/impermanence/default.nix) | Impermanence (https://github.com/nix-community/impermanence): the host starts from an empty root filesystem at every boot, and keeps only the state that an aspect declares, so nothing builds up unnoticed. |
| [`core.login-screen`](../../modules/aspects/core/login-screen/default.nix) | A login screen for `apps.niri`, made with Quickshell. It only shows the time, which turns into dots as you type your password, or into a fingerprint when you touch the sensor. Move the pointer for buttons to sleep, restart, or shut down. |
| [`core.mac-trackpad`](../../modules/aspects/core/mac-trackpad/default.nix) | Makes the pointer and two-finger scrolling accelerate like on macOS when you use a trackpad in Niri, with the acceleration curves and speeds from a MacBook Air. Mice get macOS's pointer acceleration too, but their scroll wheels don't change. Niri's `accel-speed` scales the pointer, and 0 is the same speed as macOS. Its `scroll-factor` scales scrolling. |
| [`core.mdns`](../../modules/aspects/core/mdns.nix) | Make a NixOS host reachable as `<hostname>.local` on the LAN, and let it resolve other hosts' `.local` names. |
| [`core.nix`](../../modules/aspects/core/nix.nix) | Turns on flakes, and adds numtide's cache (`https://cache.numtide.com`) as a substituter, so packages from llm-agents don't have to be built. |
| [`core.nixbuild`](../../modules/aspects/core/nixbuild/default.nix) | Send Linux builds to nixbuild.net. The host's `core.nixbuild.systems` setting chooses which systems' builds go there. The nix-daemon signs in as root with `ssh-key.age`, so add `ssh-key.pub` to your nixbuild.net account. |
| [`core.nixpkgs`](../../modules/aspects/core/nixpkgs.nix) | Applies this flake's overlays to nixpkgs on every host, and has Home Manager use the host's nixpkgs instead of its own. |
| [`core.oomd`](../../modules/aspects/core/oomd.nix) | Keeps a NixOS desktop responsive when memory runs low. `systemd-oomd` closes apps, and never the compositor, bar, or audio, which also keep some memory to themselves. |
| [`core.oracle-cloud`](../../modules/aspects/core/oracle-cloud.nix) | Configure a NixOS host for its Oracle Cloud VM. `provision-oracle-cloud` creates a VM for every host that includes this aspect. |
| [`core.pleasance-key`](../../modules/aspects/core/pleasance-key/default.nix) | A read-only deploy key for pleasance (see docs/pleasance.md), so that root can fetch it on any host (e.g., for `sudo nixos-rebuild`, or comin). Users still fetch it with their own SSH keys. |
| [`core.sshd`](../../modules/aspects/core/sshd.nix) | Runs an SSH server on NixOS hosts, with password logins turned off. You log in as `root`, with the SSH key of any user in this flake. When the host runs Newt, you can also reach it through Pangolin. |
| [`core.wayland-session`](../../modules/aspects/core/wayland-session/default.nix) | What Niri needs around it on NixOS: a lock screen, commands for the volume and brightness keys, a clipboard tool, and the cursor, font, and terminal that its config names. Electron apps run natively on Wayland. `apps.niri` brings it. |
| [`core.window-buttons`](../../modules/aspects/core/window-buttons.nix) | Hides the close, minimize, and maximize buttons in window title bars on Linux, since the window manager has key bindings for them. It covers GTK and Electron apps that follow GNOME's button layout, but not apps that draw their own buttons. |
| [`core.xdg`](../../modules/aspects/core/xdg.nix) | Keep app-owned files in the XDG base directories instead of in dotfiles scattered across the home directory. |
| [`core.zram`](../../modules/aspects/core/zram.nix) | In-RAM compressed swap (`lz4`, up to 100% of RAM, capped at 8 GiB), with virtual memory tuned for swap that lives in RAM. Don't combine with a disk swapfile. |

## `fonts`

| Aspect | What it's for |
| ------ | ------------- |
| [`fonts.cultivar`](../../modules/aspects/fonts/cultivar.nix) | Cultivar, a typeface made for developers. |
| [`fonts.nerd-symbols`](../../modules/aspects/fonts/nerd-symbols.nix) | Nerd Font symbols, as an icon-only font that apps fall back to, so no other font needs patching. |
| [`fonts.system-ui`](../../modules/aspects/fonts/system-ui.nix) | The default fonts on Linux: Unifora in GTK apps, and wherever an app or website asks for `system-ui` or `sans-serif`, and Cultivar for `monospace`. |
| [`fonts.unifora`](../../modules/aspects/fonts/unifora.nix) | Unifora, a typeface. It isn't free to share, so Pleasance adds the font itself, and without Pleasance, this does nothing. |

## `integrations`

| Aspect | What it's for |
| ------ | ------------- |
| [`integrations.gram-opencode`](../../modules/aspects/integrations/gram-opencode.nix) | Let OpenCode, started in Gram's terminal with fish, read Gram's open file and selection. Gram only saves selections when its `restore_on_startup` setting isn't `"empty_tab"`. |

## `macos`

| Aspect | What it's for |
| ------ | ------------- |
| [`macos.bennie`](../../modules/aspects/macos/bennie.nix) | Sets your wallpaper to a solid colour that follows light and dark mode, using bennie. It's applied when you switch, and only if you're signed in to the desktop; otherwise it waits for the next switch. |
| [`macos.defaults`](../../modules/aspects/macos/defaults/default.nix) | macOS user defaults, with one nested aspect per area, such as `macos.defaults.dock`. |
| [`macos.defaults.appearance`](../../modules/aspects/macos/defaults/appearance.nix) | macOS's look: light and dark mode switching on their own, a graphite accent, tinted icons, small sidebar icons, no wallpaper tint in windows, and scroll bars only while scrolling. |
| [`macos.defaults.apply`](../../modules/aspects/macos/defaults/apply.nix) | Applies changes to macOS user defaults (`targets.darwin.defaults` and `targets.darwin.currentHostDefaults`) on switch, without logging out. |
| [`macos.defaults.dock`](../../modules/aspects/macos/defaults/dock.nix) | The Dock: hidden until you need it, with no recent apps, a fixed size, and Spaces kept in the order you put them. |
| [`macos.defaults.finder`](../../modules/aspects/macos/defaults/finder.nix) | Finder: every file extension shown, list view, folders first, searches in the current folder, and the path bar. It also stops leaving `.DS_Store` files on network and USB drives. |
| [`macos.defaults.keyboard`](../../modules/aspects/macos/defaults/keyboard.nix) | The keyboard: a fast key repeat (instead of the accent pop-up), full keyboard navigation, no autocorrect, auto-capitalization, or smart punctuation, and the Globe (fn) key and dictation turned off. |
| [`macos.defaults.locale`](../../modules/aspects/macos/defaults/locale.nix) | Canadian English, with metric units, 24-hour time, ISO dates (`2026-12-31`), and weeks that start on Monday. |
| [`macos.defaults.menubar`](../../modules/aspects/macos/defaults/menubar.nix) | The menu bar: hidden until you need it, without the Spotlight or input menu icons. |
| [`macos.defaults.privacy`](../../modules/aspects/macos/defaults/privacy.nix) | Turns off Apple's personalized ads. |
| [`macos.defaults.screenshots`](../../modules/aspects/macos/defaults/screenshots.nix) | Screenshots go to the clipboard, not to files, and have no window shadow. |
| [`macos.defaults.trackpad`](../../modules/aspects/macos/defaults/trackpad.nix) | The trackpad: tap to click, no Force Click, and quieter clicks. |
| [`macos.defaults.windows`](../../modules/aspects/macos/defaults/windows.nix) | Windows: clicking the wallpaper doesn't hide them, dragging one to a screen edge doesn't tile it, and save dialogs open expanded, saving to the Mac instead of iCloud. |
| [`macos.dock-apps`](../../modules/aspects/macos/dock-apps.nix) | Pins the given aspects' apps to the macOS Dock. It replaces the whole list of pinned apps, so each switch unpins any app you pinned by hand. |
| [`macos.file-handlers`](../../modules/aspects/macos/file-handlers/default.nix) | Makes the given aspects the macOS default handlers for the file types they support. |
| [`macos.hushlogin`](../../modules/aspects/macos/hushlogin.nix) | Hides the "Last login" message when you open a terminal on a Mac. |
| [`macos.launchd-env`](../../modules/aspects/macos/launchd-env.nix) | Copies every `home.sessionVariables` entry into your launchd session, so GUI apps launched from Finder, Spotlight, or the Dock see the same environment as your shell. Entries that contain `$` are skipped, since launchd doesn't expand shell syntax. |
| [`macos.link-apps`](../../modules/aspects/macos/link-apps.nix) | Symlinks Home Manager's apps into `~/Applications/Home Manager Apps` instead of copying them, to save space. |
| [`macos.pared`](../../modules/aspects/macos/pared.nix) | Installs Pared, which chooses which of macOS's AI features to keep. Every feature is off unless you turn it back on with `programs.pared.features.<name> = true`. |
| [`macos.startup-chime`](../../modules/aspects/macos/startup-chime.nix) | Turns off the chime a Mac plays when it starts up. The setting is stored in the Mac's firmware, so it covers other systems on the same Mac too. |
| [`macos.touchid-auth`](../../modules/aspects/macos/touchid-auth.nix) | Lets you approve `sudo` with Touch ID instead of your password, including inside tmux and screen. |

### `dock-apps`, for `macos.dock-apps`

Declared by the aspects you give [`macos.dock-apps`](../../modules/aspects/macos/dock-apps.nix).

The `.app` paths an app aspect pins to the Dock, in order, as a
function called with only `pkgs`, `inputs'`, and `self'`.

- Type: `list of string`

### `file-types`, for `macos.file-handlers`

Declared by the aspects you give [`macos.file-handlers`](../../modules/aspects/macos/file-handlers/default.nix).

What an app aspect's app can open, as a function called with only
`pkgs`, `inputs'`, and `self'`.

| Field | Type | Default | What it's for |
| ----- | ---- | ------- | ------------- |
| `app` | `string` | none, required | The app to open these with: an `.app` path, or a bundle ID for apps installed outside Nix. |
| `extensions` | `list of string` | `[ ]` | File name extensions, without the leading dot. For example, `[ "md" "json" ]`. |
| `schemes` | `list of string` | `[ ]` | URL schemes, without the `:`. For example, `[ "https" ]`. |
| `utis` | `list of string` | `[ ]` | Uniform type identifiers (see https://developer.apple.com/documentation/uniformtypeidentifiers/system-declared-uniform-type-identifiers). For example, `[ "public.plain-text" ]`. |

## `roles`

| Aspect | What it's for |
| ------ | ------------- |
| [`roles.base`](../../modules/aspects/roles/base.nix) | The Base role, which nearly every host includes: Nix's own settings, a faster evaluator (iets), nixpkgs with this flake's overlays, and hardware detection on NixOS. |
| [`roles.linux-workstation`](../../modules/aspects/roles/linux-workstation.nix) | A NixOS machine that someone sits at, with the Niri window manager, the Vicinae launcher, a login screen made with Quickshell, no window buttons, compressed zram swap, and `systemd-oomd` watching user apps. |
| [`roles.mac-workstation`](../../modules/aspects/roles/mac-workstation.nix) | A Mac that someone sits at. It sets up macOS (defaults, Touch ID for `sudo`, Home Manager apps linked into `~/Applications`, and so on), and deploys itself only overnight, so it never switches while in use. |
| [`roles.server`](../../modules/aspects/roles/server.nix) | A headless NixOS machine that you reach over SSH. It deploys itself from this flake's main branch, reboots overnight when a deployment needs it, and lets `nh` show package diffs when you deploy to it by hand. |

## `secrets`

| Aspect | What it's for |
| ------ | ------------- |
| [`secrets.agenix`](../../modules/aspects/secrets/agenix.nix) | Secrets with agenix (https://github.com/ryantm/agenix) and agenix-rekey (https://github.com/oddlama/agenix-rekey), using only post-quantum encryption. |
| [`secrets.agenix.hosts`](../../modules/aspects/secrets/agenix.nix) | The part of `secrets.agenix` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`secrets.agenix.users`](../../modules/aspects/secrets/agenix.nix) | The part of `secrets.agenix` for each user. Every user gets it through `den.schema.user.includes`, so you don't include it yourself. |
| [`secrets.ssh-keys`](../../modules/aspects/secrets/ssh-keys/default.nix) | SSH keys for hosts and users, generated and deployed with agenix. |
| [`secrets.ssh-keys.fleet`](../../modules/aspects/secrets/ssh-keys/fleet.nix) | SSH trust across the fleet: the Den attributes that hosts and users emit their public SSH keys under, and the policies that collect them from every host and user. |
| [`secrets.ssh-keys.hosts`](../../modules/aspects/secrets/ssh-keys/default.nix) | The part of `secrets.ssh-keys` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`secrets.ssh-keys.users`](../../modules/aspects/secrets/ssh-keys/default.nix) | The part of `secrets.ssh-keys` for each user. Every user gets it through `den.schema.user.includes`, so you don't include it yourself. |

## `services`

| Aspect | What it's for |
| ------ | ------------- |
| [`services.bookorbit`](../../modules/aspects/services/bookorbit/default.nix) | Runs BookOrbit, a library and reader for ebooks, PDFs, audiobooks, and comics. Put your books in `/srv/books` on its host. It's served at `garden.domains.anonymous.bookorbit` through Pangolin, or on port 3000 of the host when neither Newt nor Pangolin runs there. The host's `services.bookorbit.libraryDirectory` and `services.bookorbit.port` settings change the folder and the port. |
| [`services.corten-matrix`](../../modules/aspects/services/corten-matrix/default.nix) | Corten-Matrix (https://corten-matrix.com), a Matrix to iMessage bridge. The README.md beside this aspect has the setup steps and fixes for common problems. |
| [`services.dawarich`](../../modules/aspects/services/dawarich/default.nix) | Runs Dawarich, a location-tracking app, on `127.0.0.1` (default port 3001; change it with `services.dawarich.port`). Pangolin serves it at `garden.domains.anonymous.dawarich`, keeping it private except for shared location links. |
| [`services.newt`](../../modules/aspects/services/newt/default.nix) | Runs Newt, which joins this host to Pangolin as a site, so Pangolin can reach the services the host lists in `pangolin-resources`. |
| [`services.pangolin`](../../modules/aspects/services/pangolin/default.nix) | Runs Pangolin, with Traefik in front of it and a wildcard certificate for `garden.domains.anonymous`. `services.pangolin.resources` sets up what it serves. |
| [`services.pangolin-cli`](../../modules/aspects/services/pangolin-cli/default.nix) | Pangolin's CLI (https://docs.pangolin.net/manage/clients/platforms/cli), connected as a machine client, so this host can reach private services (see pangolin-resources) without anyone signing in. |
| [`services.pangolin.fleet`](../../modules/aspects/services/pangolin/fleet.nix) | What Pangolin's host gathers from the rest of the fleet: the Den attributes that hosts emit for Pangolin, and the policies that collect them from every host. |
| [`services.pangolin.resources`](../../modules/aspects/services/pangolin/resources.nix) | What Pangolin serves: turns the sites, clients, and services that `services.pangolin.fleet` gathers into Pangolin's own records, and into Traefik routes for the services on Pangolin's own host. It fails for services that Pangolin can't serve as asked. |
| [`services.pangolin.ssh`](../../modules/aspects/services/pangolin/ssh.nix) | Lets SSH reach other hosts through Pangolin by their bare name (`ssh aloe`), when they run Newt (see `pangolin-resources`). SSH tries the host's alias (`aloe.internal`) first, which Pangolin's client resolves, and falls back to the bare name if the alias doesn't resolve. |
| [`services.pocket-id`](../../modules/aspects/services/pocket-id/default.nix) | Runs Pocket ID, which signs you in to other services with a passkey. Services on any host add themselves as clients through `pocket-id-clients`. |
| [`services.readeck`](../../modules/aspects/services/readeck/default.nix) | Runs Readeck, a read-later and bookmark manager, on `127.0.0.1` (default port 8000; change it with `services.readeck.port`). Pangolin serves it privately at `garden.domains.anonymous.readeck`. |
