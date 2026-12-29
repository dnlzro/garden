<!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
<!-- Use `nix run .#write-files` to regenerate it. -->

# `rose-linux`

NixOS on `aarch64-linux`, with `daniel` as its User. Its aspect is in [`modules/hosts/rose-linux`](../../modules/hosts/rose-linux/default.nix).

These are the aspects rose-linux gets, from its own aspect, its Roles, the Default aspect, and its Users, with a mark for each one a User gets. To see why it gets one, follow the route in the [README](../../README.md#how-a-hosts-aspects-are-chosen). The descriptions are in the [catalogue](README.md).

| Aspect | `daniel` | What it's for |
| ------ | :-: | ------------- |
| [`apps.ai.claude-code`](../../modules/aspects/apps/ai/claude-code.nix) | ✓ | Claude Code, Anthropic's coding agent, from llm-agents. Its global instructions are the `AGENTS.md` in this aspect's folder. It uses the MCP servers Home Manager knows about, and has its bundled skills, Claude.ai connectors, and commit attribution turned off. |
| [`apps.ai.opencode`](../../modules/aspects/apps/ai/opencode/default.nix) | ✓ | OpenCode, a coding agent, from llm-agents. It runs Anthropic models through Claude Code, uses the MCP servers Home Manager knows about, and doesn't update itself. With Gram, it can read the editor's state (see `integrations.gram-opencode`). |
| [`apps.ai.skills`](../../modules/aspects/apps/ai/skills/default.nix) | ✓ | Install agent skills globally, from the packs that aspects produce under the `agent-skills` Den attribute. |
| [`apps.ai.skills.mattpocock`](../../modules/aspects/apps/ai/skills/mattpocock.nix) | ✓ | Matt Pocock's engineering and productivity agent skills (`mattpocock/skills`). |
| [`apps.ai.t3code`](../../modules/aspects/apps/ai/t3code/default.nix) | ✓ | T3 Code, a desktop app for coding agents, from llm-agents. It uses the agents that are already installed. Its settings are linked in place, and auto-updates and telemetry are turned off. |
| [`apps.browsers.zen`](../../modules/aspects/apps/browsers/zen/default.nix) | ✓ | Zen, a Firefox browser, from its beta releases, with its add-ons, bookmarks, keyboard shortcuts, policies, and profiles. On macOS, the app is renamed to just "Zen". It can be pinned to the Dock (see `macos.dock-apps`) and opened for web links (see `macos.file-handlers`). |
| [`apps.comma`](../../modules/aspects/apps/comma.nix) | ✓ | comma, which runs a program from nixpkgs without installing it, like `, cowsay hi`. It comes with a prebuilt nix-index database, so it doesn't have to index nixpkgs first, and `, -s` opens your own shell, even on macOS. |
| [`apps.gh`](../../modules/aspects/apps/gh.nix) | ✓ | GitHub's CLI, `gh`. |
| [`apps.ghostty`](../../modules/aspects/apps/ghostty/default.nix) | ✓ | Ghostty, a terminal, with its config linked in place so you can edit it without a rebuild. It brings the fonts its config names. |
| [`apps.git`](../../modules/aspects/apps/git.nix) | ✓ | Git, with your name and email from your `identity`, commits signed with your SSH key, and lazygit (as `lg`). On a Mac, it ignores Finder's `.DS_Store` files. |
| [`apps.gram`](../../modules/aspects/apps/gram/default.nix) | ✓ | Gram, a code editor, set as your `EDITOR`. Its settings and keymap are linked in place, so you can edit them without a rebuild, and on a Mac, its data lives where it would on Linux. It brings the fonts its settings name, and works with OpenCode (see `integrations.gram-opencode`). |
| [`apps.jj`](../../modules/aspects/apps/jj.nix) | ✓ | Jujutsu (`jj`), a version-control tool that works on Git repos, with jjui. It uses your name and email from your `identity`, signs commits with your SSH key when you push them, and `jj push` runs the repo's pre-push hooks first. |
| [`apps.nh`](../../modules/aspects/apps/nh.nix) | ✓ | nh, a nicer front end for switching to a new configuration, pointed at your flake's checkout (`home.flakeDirectory`). |
| [`apps.nixpkgs-track`](../../modules/aspects/apps/nixpkgs-track.nix) | ✓ | nixpkgs-track, which shows the branches a nixpkgs pull request has reached. It can also save a list of pull requests to check later. |
| [`apps.obsidian`](../../modules/aspects/apps/obsidian/default.nix) | ✓ | Install Obsidian, with appearance and hotkeys shared by every vault directly under the directory in the user's `apps.obsidian.vaultsDirectory` setting (required). Each activation links every vault's `.obsidian/appearance.json` and `.obsidian/hotkeys.json` to the shared copies in `~/.config/obsidian-shared`, so a new vault gets them at the next switch. A vault that already has its own copy of a file keeps it, with a warning; move the file aside to use the shared one. |
| [`apps.shell.direnv`](../../modules/aspects/apps/shell/direnv.nix) | ✓ | direnv, with nix-direnv, so a project's dev shell loads when you `cd` into it, and stays cached. It's quiet about it, and Git ignores `.envrc` and `.direnv`. |
| [`apps.shell.fish`](../../modules/aspects/apps/shell/fish.nix) | ✓ | The fish shell, without its greeting. To make it your login shell, also include `den.batteries.user-shell "fish"`. |
| [`apps.shell.starship`](../../modules/aspects/apps/shell/starship/default.nix) | ✓ | Starship, a shell prompt, with a transient prompt. Its config is linked in place so you can edit it without a rebuild. |
| [`apps.sway`](../../modules/aspects/apps/sway/default.nix) |  | Sway, a tiling Wayland compositor for NixOS. Its config is linked in place so you can edit it without a rebuild. It brings the cursor and font its config names. |
| [`apps.yt-dlp`](../../modules/aspects/apps/yt-dlp.nix) | ✓ | yt-dlp, for downloading videos (as `yt`), with a plugin that gets past YouTube's bot checks. Downloads keep their metadata, chapters, and thumbnail, and never overwrite a file. |
| [`core.checkouts`](../../modules/aspects/core/checkouts.nix) | ✓ | Clone repos into place, if they aren't there yet: |
| [`core.cursor`](../../modules/aspects/core/cursor.nix) |  | The macOS mouse cursor on Linux, at about the size it is on a Mac. |
| [`core.dark-mode`](../../modules/aspects/core/dark-mode.nix) |  | System-wide dark and light mode on Linux. darkman switches at sunrise and sunset in Toronto, wherever the machine is. It sets the GNOME colour scheme that the desktop portal reports, which GTK apps and Zen follow. |
| [`core.define-user`](../../modules/aspects/core/define-user.nix) | ✓ | Den's define-user battery, plus parity on nix-darwin, where users would otherwise get no home directory and stay hidden. Each user on a darwin host needs an explicit `uid`. |
| [`core.facter`](../../modules/aspects/core/facter.nix) |  | Hardware detection on NixOS, from the host's nixos-facter report (see `host.facterReport`). `install-host` writes the report when it installs the host; until then, there's nothing to load. |
| [`core.github-known-hosts`](../../modules/aspects/core/github-known-hosts.nix) |  | Trust GitHub's SSH host keys (see garden.githubHostKeys), so fetching from GitHub over SSH never stops at a prompt about an unknown host. |
| [`core.home-symlinks`](../../modules/aspects/core/home-symlinks.nix) | ✓ | Link dotfiles to their copies in your local flake checkout, like GNU Stow, so you can edit them without a rebuild. |
| [`core.hostname`](../../modules/aspects/core/hostname.nix) |  | Den's hostname battery, plus a formatted display name and a NixOS `networking.hostId` derived from the hostname. |
| [`core.mac-keys`](../../modules/aspects/core/mac-keys.nix) |  | macOS-style Cmd shortcuts on NixOS, like Cmd+C and Cmd+V. keyd makes Cmd act as Ctrl in every app, and leaves the real Ctrl key alone. Cmd+Left and Cmd+Right act as Home and End, and with `apps.sway`, Cmd+Q quits the app. |
| [`core.mdns`](../../modules/aspects/core/mdns.nix) |  | Make a NixOS host reachable as `<hostname>.local` on the LAN, and let it resolve other hosts' `.local` names. |
| [`core.nix`](../../modules/aspects/core/nix.nix) |  | Turns on flakes, and adds numtide's cache (`https://cache.numtide.com`) as a substituter, so packages from llm-agents don't have to be built. |
| [`core.nixpkgs`](../../modules/aspects/core/nixpkgs.nix) |  | Applies this flake's overlays to nixpkgs on every host, and has Home Manager use the host's nixpkgs instead of its own. |
| [`core.pleasance-key`](../../modules/aspects/core/pleasance-key/default.nix) |  | A read-only deploy key for pleasance (see docs/pleasance.md), so that root can fetch it on any host (e.g., for `sudo nixos-rebuild`, or comin). Users still fetch it with their own SSH keys. |
| [`core.regreet`](../../modules/aspects/core/regreet.nix) |  | ReGreet, a graphical login greeter on NixOS, run by greetd inside a minimal Sway. It remembers the last user and session, and uses the same cursor and system UI font as the desktop. |
| [`core.sshd`](../../modules/aspects/core/sshd.nix) |  | Runs an SSH server on NixOS hosts, with password logins turned off. You log in as `root`, with the SSH key of any user in this flake. When the host runs Newt, you can also reach it through Pangolin. |
| [`core.xdg`](../../modules/aspects/core/xdg.nix) | ✓ | Keep app-owned files in the XDG base directories instead of in dotfiles scattered across the home directory. |
| [`fonts.cultivar`](../../modules/aspects/fonts/cultivar.nix) | ✓ | Cultivar, a typeface made for developers. |
| [`fonts.nerd-symbols`](../../modules/aspects/fonts/nerd-symbols.nix) | ✓ | Nerd Font symbols, as an icon-only font that apps fall back to, so no other font needs patching. |
| [`fonts.system-ui`](../../modules/aspects/fonts/system-ui.nix) |  | The default fonts on Linux: Unifora in GTK apps, and wherever an app or website asks for `system-ui` or `sans-serif`, and Cultivar for `monospace`. |
| [`fonts.unifora`](../../modules/aspects/fonts/unifora.nix) | ✓ | Unifora, a typeface. It isn't free to share, so Pleasance adds the font itself, and without Pleasance, this does nothing. |
| [`integrations.gram-opencode`](../../modules/aspects/integrations/gram-opencode.nix) | ✓ | Let OpenCode, started in Gram's terminal with fish, read Gram's open file and selection. Gram only saves selections when its `restore_on_startup` setting isn't `"empty_tab"`. |
| [`macos.launchd-env`](../../modules/aspects/macos/launchd-env.nix) | ✓ | Sets environment variables in your launchd session, so GUI apps launched from Finder, Spotlight, or the Dock see them. Your shell environment doesn't reach those apps. |
| [`roles.base`](../../modules/aspects/roles/base.nix) |  | The Base role, which nearly every host includes: Nix's own settings, nixpkgs with this flake's overlays, and hardware detection on NixOS. |
| [`roles.linux-workstation`](../../modules/aspects/roles/linux-workstation.nix) |  | A NixOS machine that someone sits at, with the Sway window manager, macOS-style Cmd shortcuts, and ReGreet as its login greeter. |
| [`secrets.agenix.hosts`](../../modules/aspects/secrets/agenix.nix) |  | The part of `secrets.agenix` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`secrets.agenix.users`](../../modules/aspects/secrets/agenix.nix) | ✓ | The part of `secrets.agenix` for each user. Every user gets it through `den.schema.user.includes`, so you don't include it yourself. |
| [`secrets.ssh-keys.fleet`](../../modules/aspects/secrets/ssh-keys/fleet.nix) |  | SSH trust across the fleet: the Den attributes that hosts and users emit their public SSH keys under, and the policies that collect them from every host and user. |
| [`secrets.ssh-keys.hosts`](../../modules/aspects/secrets/ssh-keys/default.nix) |  | The part of `secrets.ssh-keys` for each host. Every host gets it through `den.schema.host.includes`, so you don't include it yourself. |
| [`secrets.ssh-keys.users`](../../modules/aspects/secrets/ssh-keys/default.nix) | ✓ | The part of `secrets.ssh-keys` for each user. Every user gets it through `den.schema.user.includes`, so you don't include it yourself. |
