# App config nobody asked for yet

This flake doesn't add a program, or config for one, because a checklist or audit suggests it. It adds them when they're actually used or missed: a shell abbreviation you keep typing out, a tool you install by hand, a prompt segment you want.

## Why this is out of scope

Config is personal, so a guess at it is probably wrong, and an aspect for a tool that isn't used is still code to read and keep working through Home Manager and nixpkgs updates. Adding one later is cheap:

- **New tools:** an aspect file under `modules/aspects/apps/`, included by the user (e.g., `modules/users/daniel/default.nix`).
- **Settings for existing tools:** many are symlinked into the repo (e.g., `starship.toml`, `config.ghostty`), so changes made while using them already land in the repo.

This doesn't cover setting things up ahead of time when the cost is a line and the benefit is real, like pointing programs at the XDG directories before they're installed (see `core.xdg`).

## Prior requests

- [app-layer/01: Give fish real config](../.scratch/app-layer/issues/01-fish-config.md)
- [app-layer/02: Fill in `starship.toml`](../.scratch/app-layer/issues/02-fill-in-starship.md)
- [app-layer/03: Add a multiplexer, or decide Ghostty splits are enough](../.scratch/app-layer/issues/03-multiplexer.md)
- [app-layer/04: Consider more app aspects](../.scratch/app-layer/issues/04-more-app-aspects.md)
