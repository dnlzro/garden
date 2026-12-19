{
  den.aspects.apps.git = {
    description = ''
      Git, with your name and email from your `identity`, commits signed with
      your SSH key, and lazygit (as `lg`). On a Mac, it ignores Finder's
      `.DS_Store` files.
    '';

    homeManager =
      {
        config,
        identity,
        user,
        ...
      }:
      let
        inherit (builtins.head identity) name email;
      in
      {
        programs.git = {
          enable = true;

          settings.user = { inherit name email; };

          signing = {
            format = "ssh";
            key = config.age.secrets.ssh-key.path;
            signByDefault = true;
            allowedSigners = "${email} ${builtins.readFile user.keys.ssh.pub}";
          };
        };

        programs.lazygit.enable = true;

        home.shellAliases.lg = "lazygit";
      };

    # NOTE: jj reads these too, from git's global excludes file
    homeDarwin.programs.git.ignores = [
      ".DS_Store"
      "._*"
    ];
  };
}
