{
  config,
  den,
  lib,
  ...
}:
let
  pleasanceUrl = lib.removePrefix "git+" config.flake-file.inputs.pleasance.url;
in
{
  den.users.daniel = {
    classes = [ "homeManager" ];
    identity = {
      name = "Daniel Lazaro";
      email = "git@dlazaro.ca";
    };
    settings.apps.obsidian.vaultsDirectory = "notes";
  };

  den.aspects.daniel = {
    includes = [
      den.batteries.host-aspects
      (den.batteries.user-shell "fish")
    ]
    ++ (with den.aspects; [
      apps.ai.antigravity-cli
      apps.ai.claude-code
      apps.ai.opencode
      apps.ai.skills.mattpocock
      apps.ai.t3code
      apps.browsers.zen
      apps.comma
      apps.gram
      apps.obsidian
      apps.shell.starship
      apps.shell.direnv
      apps.shell.fish
      apps.gh
      apps.git
      apps.jj
      apps.nh
      apps.nixpkgs-track
      apps.yt-dlp
    ]);

    homeManager =
      { config, ... }:
      {
        # See core.home-symlinks and core.checkouts
        home.flakeDirectory = "${config.home.homeDirectory}/garden";
        home.privateDirectory = "${config.home.flakeDirectory}/pleasance";

        home.checkouts = {
          garden = {
            path = config.home.flakeDirectory;
            url = "ssh://git@github.com/dnlzro/garden.git";
          };
          pleasance = {
            path = config.home.privateDirectory;
            url = pleasanceUrl;
          };
        };
      };
  };
}
