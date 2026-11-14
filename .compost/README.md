This is where old config goes when it isn't in use now, but might still be useful in the future.

The compost heap should not grow forever. Revist it regularly. If something has found a use, move it back into `modules/` and adapt it. If it's been sitting here a while with no plans for it, delete it.

### `system-defaults/`

macOS settings, applied per user through Home Manager. The current flake has no system settings at all, apart from the Dock's pinned apps (`den.batteries.dock-apps`).

- `preferences/appearance.nix`: grey accent, tinted icons, small sidebar icons, no wallpaper tinting, scrollbars only while scrolling.
- `preferences/dock.nix`: auto-hide with no delay, icon size 40, scale effect, no recents or stacks, locked size.
- `preferences/inputs.nix`: fast key repeat, no accent pop-up on key hold, Tab moves through all controls, no autocorrect or smart punctuation, no text replacements, dictation off.
- `preferences/locale.nix`: Canadian English, Monday first, `y-MM-dd` dates, metric.
- `preferences/menubar.nix`: auto-hide the menu bar, hide the Spotlight and input menu icons.
- `preferences/TODO.md`: a note about a tool for finding preference keys.
- `scripts.nix`: restarts the Dock and Finder only when their settings actually changed, then runs `activateSettings -u` so changes apply without logging out.

These use Home Manager's built-in `targets.darwin.defaults`, so they work with the current flake as-is, apart from the aspect names. Pinned Dock apps are left to `den.batteries.dock-apps`.

### `homebrew/`

Homebrew managed through [nix-homebrew](https://github.com/zhaofengli/nix-homebrew), for apps that aren't in nixpkgs or work better as casks. The current flake has no Homebrew.

- `default.nix`: sets up nix-homebrew and `homebrew` (removes anything not declared, upgrades on switch). It also adds a `homebrew` class so other aspects can add their own brews and casks.
- `user-group.nix`: a dedicated `homebrew` user and group (uid/gid 420) that owns the installation, with passwordless `sudo` for it. This keeps Homebrew out of your own account.
- `unquarantine/`: removes the quarantine flag from cask apps after each install or upgrade, so Gatekeeper doesn't prompt every time one opens. It also adds a fish `brew` wrapper that runs commands as the `homebrew` user.

Needs the `nix-homebrew` flake input.

### `is-admin.nix`

Adds an `isAdmin` option to nix-darwin users, which adds them to or removes them from the macOS `admin` group on switch. Right now admin rights aren't declared anywhere, so they depend on however the account was first set up. The old `rose` host set `isAdmin = true` for `daniel`.

### `zen-browser/`

A fully declared [Zen](https://zen-browser.app) setup. Helium replaced it, so this only matters if you switch back or want a Firefox-based browser alongside.

- `_policies.nix`: browser policies such as no telemetry, AI features, password manager or sponsored content, DuckDuckGo as the only search engine, strict tracking protection, and the toolbar layout.
- `_profiles.nix`: a `Default` profile with Primary and Work spaces, a Work container, Bitwarden and uBlock Origin, compact mode and tabs on the right, plus a separate `Shopping` profile.
- `userChrome.css`: hides the sidebar's top button bar and tidies the padding around the sidebar and URL bar.
- `default.nix`: puts it together, sets Zen as the default browser, names the app "Zen" instead of "Zen Beta", and pins it to the Dock.

Needs the `zen-browser` and `firefox-addons` flake inputs. To fit the current flake, swap `setAsDefaultBrowser` for the `file-types` quirk so it works with `den.batteries.file-handlers` (like Helium does). Check that its `dock-apps` value still works with the battery.
