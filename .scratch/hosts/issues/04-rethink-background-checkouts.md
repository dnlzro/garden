# 04: Rethink how checkouts get cloned on a new host

**Status:** needs-triage

**Source:** two notes in my prose review (`.scratch/desloppify/notes.md`), on `core.checkouts`'s description and the "checkouts that core.checkouts clones in the background" comment in `modules/aspects/core/home-symlinks.nix`.

Revisit `core.checkouts` (`modules/aspects/core/checkouts.nix`) and re-evaluate whether its complexity pays for itself, particularly cloning missing checkouts in the background.

Today, every user's `home.checkouts` holds this flake and pleasance (`modules/den/defaults.nix`). At sign-in, a systemd user service (Linux) or launchd agent (macOS) clones any that are missing, retrying a few times in case the network or the user's SSH key isn't ready. A checkout only goes missing on a new host, after the bootstrap (`modules/meta/bootstrap`), so this machinery runs for real about once per host.

The background clone has knock-on costs elsewhere:

- `core.home-symlinks` has to treat a missing checkout as "not cloned yet" rather than broken (`pendingCheckout` in `modules/aspects/core/home-symlinks.nix`): it warns instead of failing, creates nothing inside it so the clone finds it empty, and only makes the links and private files inside the checkouts on the next switch.
- On macOS, the launchd agent isn't ordered after the user's agenix secrets, so it relies on the retries.

Questions to answer:

- Could the clone happen in the foreground instead, e.g., as a bootstrap step or a one-off command run after the first sign-in, so `home-symlinks` can assume the checkouts exist?
- Is a declarative `home.checkouts` option worth keeping for two repos, or would a documented manual step do?
