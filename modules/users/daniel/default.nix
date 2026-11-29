{ den, ... }: {
  den.aspects.daniel = {
    includes = [
      den.batteries.host-aspects
      (den.aspects.macos.file-handlers [
        den.aspects.apps.gram
        den.aspects.apps.browsers.zen
        den.aspects.apps.iina
      ])
      (den.aspects.macos.dock-apps [
        den.aspects.apps.browsers.zen
        den.aspects.apps.gram
      ])
      (den.batteries.user-shell "fish")
    ]
    ++ (with den.aspects; [
      apps.aerospace
      apps.ai.opencode
      apps.ai.skills.mattpocock
      apps.ai.t3code
      apps.ai.parakeet-mlx
      apps.browsers.helium
      apps.browsers.zen
      apps.comma
      apps.ghostty
      apps.gram
      apps.iina
      apps.obsidian
      apps.shell.starship
      apps.shell.direnv
      apps.shell.fish
      apps.vicinae
      apps.gh
      apps.git
      apps.jj
      apps.mole
      apps.nh
      apps.yt-dlp
      fonts.cultivar
      fonts.nerd-symbols
      macos.bennie
      macos.defaults.appearance
      macos.defaults.dock
      macos.defaults.finder
      macos.defaults.keyboard
      macos.defaults.locale
      macos.defaults.menubar
      macos.defaults.privacy
      macos.defaults.screenshots
      macos.defaults.trackpad
      macos.defaults.windows
    ]);

    identity = {
      name = "Daniel Lazaro";
      email = "git@dlazaro.ca";
    };
  };
}
