`.compost/` is where I put old and unused config that still might be useful in the future. It should be revisited and cleared out regularly. If something has found a use, move it back into `modules/` and adapt it to the current config. If it's been sitting here a while with no plans for use, delete it.

## Contents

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

Needs the `zen-browser` and `firefox-addons` flake inputs. To fit the current flake, swap `setAsDefaultBrowser` for the `file-types` quirk so it works with `macos.file-handlers` (like Helium does). Check that its `dock-apps` value still works with `macos.dock-apps`.
