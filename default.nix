# Lets non-flake Nix tools, like nixpkgs' `update-source-version`, find the
# flake's outputs with `nix-instantiate -A`.
builtins.getFlake (toString ./.)
