{
  den.aspects.apps.shell.fish = {
    description = ''
      The fish shell, without its greeting. To make it your login shell, also
      include `den.batteries.user-shell "fish"`.
    '';

    homeManager = {
      programs.fish = {
        enable = true;
        interactiveShellInit = ''
          set -g fish_greeting
        '';
      };
    };
  };
}
