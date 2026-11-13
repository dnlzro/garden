{ den, ... }: {
  den.aspects.daniel = {
    includes = [
      den.batteries.host-aspects
      (den.batteries.file-handlers [ den.aspects.apps.gram ])
      (den.batteries.dock-apps [ den.aspects.apps.gram ])
      (den.batteries.user-shell "fish")
    ]
    ++ (with den.aspects; [
      apps.ai.opencode
      apps.ai.skills
      apps.ai.t3code
      apps.ai.parakeet-mlx
      apps.ghostty
      apps.gram
      apps.obsidian
      apps.shell.starship
      apps.shell.direnv
      apps.shell.fish
      apps.vicinae
      apps.git
      apps.jj
      fonts.cultivar
      fonts.nerd-symbols
      macos.bennie
    ]);

    identity = {
      name = "Daniel Lazaro";
      email = "git@dlazaro.ca";
    };
  };
}
