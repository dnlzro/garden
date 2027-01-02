<!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
<!-- Use `nix run .#write-files` to regenerate it. -->

# Roles

What each [Role](../roles.md) is for, the Hosts that include it, and the aspects it brings.

This page is generated from the Roles themselves (see [`modules/aspects/roles`](../../modules/aspects/roles)), so edit those, not this.

## `base`

The Base role, which nearly every host includes: Nix's own settings,
a faster evaluator (iets), nixpkgs with this flake's overlays, and hardware
detection on NixOS.

Included by [`aloe`](aloe.md), [`dew`](dew.md), [`rose`](rose.md), [`rose-linux`](rose-linux.md).

| Aspect | What it's for |
| ------ | ------------- |
| [`core.facter`](../../modules/aspects/core/facter.nix) | Hardware detection on NixOS, from the host's nixos-facter report (see `host.facterReport`). `install-host` writes the report when it installs the host; until then, there's nothing to load. |
| [`core.iets`](../../modules/aspects/core/iets.nix) | iets (https://github.com/numtide/iets), a faster Nix evaluator. It stands in for `nix`, `nix-build`, `nix-shell`, and `nix-instantiate`, and hands whatever it doesn't support to the real Nix, which still runs the daemon. |
| [`core.nix`](../../modules/aspects/core/nix.nix) | Turns on flakes, and adds numtide's cache (`https://cache.numtide.com`) as a substituter, so packages from llm-agents don't have to be built. |
| [`core.nixpkgs`](../../modules/aspects/core/nixpkgs.nix) | Applies this flake's overlays to nixpkgs on every host, and has Home Manager use the host's nixpkgs instead of its own. |

## `linux-workstation`

A NixOS machine that someone sits at, with the Niri window manager,
the Vicinae launcher, a login screen made with Quickshell, no window buttons,
compressed zram swap, and `systemd-oomd` watching user apps.

Home Manager config in its aspects reaches a user only if the user
includes `den.batteries.host-aspects`.

Included by [`rose-linux`](rose-linux.md).

| Aspect | What it's for |
| ------ | ------------- |
| [`apps.niri`](../../modules/aspects/apps/niri/default.nix) | Niri, a scrollable-tiling Wayland compositor for NixOS, with its default key bindings. Its config is linked in place so you can edit it without a rebuild. |
| [`apps.vicinae`](../../modules/aspects/apps/vicinae/default.nix) | Vicinae, a launcher, with its server started at sign-in. Its settings are linked in place, so you can edit them without a rebuild, and it brings the font and themes its settings name. The themes match the side bar in `apps.niri`. On macOS, its scripts are linked too. |
| [`core.dark-mode`](../../modules/aspects/core/dark-mode.nix) | System-wide dark and light mode on Linux. darkman switches at sunrise and sunset in Toronto, wherever the machine is. It sets the GNOME colour scheme that the desktop portal reports, which GTK apps, Ghostty, Zen, and Niri's bar follow. |
| [`core.fstrim`](../../modules/aspects/core/fstrim.nix) | Skips NixOS's weekly SSD TRIM while a laptop is running on battery. |
| [`core.login-screen`](../../modules/aspects/core/login-screen/default.nix) | A login screen for `apps.niri`, made with Quickshell. It only shows the time, which turns into dots as you type your password, or into a fingerprint when you touch the sensor. Move the pointer for buttons to sleep, restart, or shut down. |
| [`core.oomd`](../../modules/aspects/core/oomd.nix) | Keeps a NixOS desktop responsive when memory runs low. `systemd-oomd` closes apps, and never the compositor, bar, or audio, which also keep some memory to themselves. |
| [`core.window-buttons`](../../modules/aspects/core/window-buttons.nix) | Hides the close, minimize, and maximize buttons in window title bars on Linux, since the window manager has key bindings for them. It covers GTK and Electron apps that follow GNOME's button layout, but not apps that draw their own buttons. |
| [`core.zram`](../../modules/aspects/core/zram.nix) | In-RAM compressed swap (`lz4`, up to 100% of RAM, capped at 8 GiB), with virtual memory tuned for swap that lives in RAM. Don't combine with a disk swapfile. |

## `mac-workstation`

A Mac that someone sits at. It sets up macOS (defaults, Touch ID for
`sudo`, Home Manager apps linked into `~/Applications`, and so on), and
deploys itself only overnight, so it never switches while in use.

Most of these aspects are Home Manager config, so they reach a user only
if the user includes `den.batteries.host-aspects`.

Included by [`rose`](rose.md).

| Aspect | What it's for |
| ------ | ------------- |
| [`core.comin.nightly`](../../modules/aspects/core/comin/nightly.nix) | Runs comin only overnight. Include it instead of core.comin on hosts that shouldn't fetch, evaluate, or switch while you're using them (i.e., interactive, graphical environments). |
| [`macos.bennie`](../../modules/aspects/macos/bennie.nix) | Sets your wallpaper to a solid colour that follows light and dark mode, using bennie. It's applied when you switch, and only if you're signed in to the desktop; otherwise it waits for the next switch. |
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
| [`macos.hushlogin`](../../modules/aspects/macos/hushlogin.nix) | Hides the "Last login" message when you open a terminal on a Mac. |
| [`macos.launchd-env`](../../modules/aspects/macos/launchd-env.nix) | Copies every `home.sessionVariables` entry into your launchd session, so GUI apps launched from Finder, Spotlight, or the Dock see the same environment as your shell. Entries that contain `$` are skipped, since launchd doesn't expand shell syntax. |
| [`macos.link-apps`](../../modules/aspects/macos/link-apps.nix) | Symlinks Home Manager's apps into `~/Applications/Home Manager Apps` instead of copying them, to save space. |
| [`macos.pared`](../../modules/aspects/macos/pared.nix) | Installs Pared, which chooses which of macOS's AI features to keep. Every feature is off unless you turn it back on with `programs.pared.features.<name> = true`. |
| [`macos.startup-chime`](../../modules/aspects/macos/startup-chime.nix) | Turns off the chime a Mac plays when it starts up. The setting is stored in the Mac's firmware, so it covers other systems on the same Mac too. |
| [`macos.touchid-auth`](../../modules/aspects/macos/touchid-auth.nix) | Lets you approve `sudo` with Touch ID instead of your password, including inside tmux and screen. |

## `server`

A headless NixOS machine that you reach over SSH. It deploys itself from
this flake's main branch, reboots overnight when a deployment needs it, and
lets `nh` show package diffs when you deploy to it by hand.

Included by [`aloe`](aloe.md), [`dew`](dew.md).

| Aspect | What it's for |
| ------ | ------------- |
| [`apps.dix`](../../modules/aspects/apps/dix.nix) | Let `nh os switch --target-host` show a package diff for this host. When the host's current system isn't in the local Nix store, nh runs dix on the host to read it. |
| [`core.auto-reboot`](../../modules/aspects/core/auto-reboot/default.nix) | Reboots a server overnight when a deployment needs it, and goes back to the last generation that worked if the new one doesn't. |
| [`core.comin`](../../modules/aspects/core/comin/default.nix) | Pull-based deploys with comin (https://github.com/nlewo/comin). |
| [`core.sshd`](../../modules/aspects/core/sshd.nix) | Runs an SSH server on NixOS hosts, with password logins turned off. You log in as `root`, with the SSH key of any user in this flake. When the host runs Newt, you can also reach it through Pangolin. |
