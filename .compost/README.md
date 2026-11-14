`.compost/` is where I put old and unused config that still might be useful in the future. It should be revisited and cleared out regularly. If something has found a use, move it back into `modules/` and adapt it to the current config. If it's been sitting here a while with no plans for use, delete it.

## Contents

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

**Added:** TODO

Homebrew installation managed by [nix-homebrew](https://github.com/zhaofengli/nix-homebrew). Mostly useful for apps that aren't in `nixpkgs` or that work better as casks. The current flake has no Homebrew; I've found that it's easy enough to package things myself (especially with AI).

### `is-admin.nix`

**Added:** TODO

Adds an `isAdmin` option to users declared by nix-darwin, so they can be automatically added to or removed from the macOS `admin` group.

### `zen-browser/`

A fully declared [Zen](https://zen-browser.app) setup. Helium replaced it, so this only matters if you switch back or want a Firefox-based browser alongside.

- `_policies.nix`: browser policies such as no telemetry, AI features, password manager or sponsored content, DuckDuckGo as the only search engine, strict tracking protection, and the toolbar layout.
- `_profiles.nix`: a `Default` profile with Primary and Work spaces, a Work container, Bitwarden and uBlock Origin, compact mode and tabs on the right, plus a separate `Shopping` profile.
- `userChrome.css`: hides the sidebar's top button bar and tidies the padding around the sidebar and URL bar.
- `default.nix`: puts it together, sets Zen as the default browser, names the app "Zen" instead of "Zen Beta", and pins it to the Dock.

Needs the `zen-browser` and `firefox-addons` flake inputs. To fit the current flake, swap `setAsDefaultBrowser` for the `file-types` quirk so it works with `den.batteries.file-handlers` (like Helium does). Check that its `dock-apps` value still works with the battery.
