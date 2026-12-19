{
  den.aspects.apps.gh = {
    description = ''
      GitHub's CLI, `gh`.
    '';

    homeManager = {
      programs.gh = {
        enable = true;
      };
    };
  };
}
