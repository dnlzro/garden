{ inputs, ... }: {
  imports = [
    # Enables flake-file with:
    # - flake-parts, for modular configuration
    # - import-tree, for automatically importing all files under /modules
    inputs.flake-file.flakeModules.dendritic
    # Deduplicate inputs by automatically adding `follows` entries
    inputs.flake-file.flakeModules.auto-follow
  ];
}
