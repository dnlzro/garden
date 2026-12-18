{ inputs, ... }: {
  imports = [
    # Declares the flake-parts, import-tree, and nixpkgs inputs that
    # /outputs.nix uses
    inputs.flake-file.flakeModules.dendritic
    inputs.flake-file.flakeModules.auto-follow
  ];

  flake-file.outputs = ''
    inputs: import ./outputs.nix inputs
  '';
}
