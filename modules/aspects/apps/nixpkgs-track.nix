{
  den.aspects.apps.nixpkgs-track = {
    description = ''
      nixpkgs-track, which shows the branches a nixpkgs pull request has
      reached. It can also save a list of pull requests to check later.
    '';

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.nixpkgs-track ];
      };
  };
}
