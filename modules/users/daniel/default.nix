{ den, ... }: {
  den.aspects.daniel = {
    includes = [
      den.batteries.host-aspects
      (den.batteries.user-shell "fish")
    ]
    ++ (with den.aspects; [
      apps.ai.claude-code
      apps.ai.opencode
      apps.ai.skills.mattpocock
      apps.browsers.helium
      apps.browsers.zen
      apps.comma
      apps.ghostty
      apps.gram
      apps.obsidian
      apps.shell.starship
      apps.shell.direnv
      apps.shell.fish
      apps.gh
      apps.git
      apps.jj
      apps.nh
      apps.yt-dlp
    ]);

    identity = {
      name = "Daniel Lazaro";
      email = "git@dlazaro.ca";
    };
  };
}
