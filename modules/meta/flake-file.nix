{ inputs, ... }: {
  imports = [
    # Declares the flake-parts, import-tree, and nixpkgs inputs that
    # /outputs.nix uses
    inputs.flake-file.flakeModules.dendritic
    # Deduplicate inputs by automatically adding `follows` entries
    inputs.flake-file.flakeModules.auto-follow
  ];

  flake-file.outputs = ''
    inputs: import ./outputs.nix inputs
  '';
}
