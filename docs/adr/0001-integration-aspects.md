# Integration aspects for config that only matters with two aspects together

Some config only matters when two aspects are both present, such as the environment variables that let OpenCode read Gram's editor state. It belongs to neither, so it gets its own aspect under `modules/aspects/integrations/`, named after the last part of each aspect's name, in alphabetical order, joined with `-` (e.g., `integrations.gram-opencode`). Both aspects include it, and it only applies its config when the user (or host) has both, by checking `hasAspect` inside its class config.

The test: if one aspect just follows a standard the other already understands, the config belongs to that aspect, as Home Manager does it (e.g., an app's fish integration or completions stay with the app, not with fish). Only config that matters solely when both are present is an integration. macOS-only config stays in each app's `homeDarwin`.

## Considered Options

- **In one of the two aspects, conditional on the other** (how gram used to do it): it reads as if it belongs to that aspect, and nobody looking at the other one finds it.
- **A nested aspect, like `apps.ai.opencode.gram`, or adding to an existing nested aspect from another file:** Den keeps only one `homeManager` when an aspect nested more than one level deep is defined in several files (see `modules/meta/_import-modules.nix`). Integrations always live at their own path.
- **Including every integration from the default aspect:** it hides where an integration comes from, and the default aspect's parametric includes run again for each user on a host.
- **Deciding `includes` with `hasAspect`:** this is infinite recursion, since `hasAspect` reads the very tree that `includes` builds.
