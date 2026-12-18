{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Let OpenCode, started in Gram's terminal with fish, read Gram's open file
    and selection. Gram only saves selections when its `restore_on_startup`
    setting isn't `"empty_tab"`.

    `apps.gram` and `apps.ai.opencode` both include this aspect. It only
    applies when you have both.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, user, ... }:
      {
        # OpenCode only reads editor state (open file, selection) from Zed: when
        # `ZED_TERM=true`, it reads Zed's database, or `OPENCODE_ZED_DB` if set.
        # Gram is a Zed fork with the same database schema, so setting both in
        # Gram's terminal works.
        #
        # NOTE: `hasAspect` must only be used inside class config like this, or
        # through `den.lib.policy.when`. Never use it to decide plain
        # `includes`, as that would cause infinite recursion.
        config =
          lib.mkIf (user.hasAspect den.aspects.apps.gram && user.hasAspect den.aspects.apps.ai.opencode)
            {
              programs.fish.interactiveShellInit = ''
                if test "$TERM_PROGRAM" = gram
                  set -gx ZED_TERM true
                  set -gx OPENCODE_ZED_DB ${lib.escapeShellArg "${config.xdg.dataHome}/gram/db/0-stable/db.sqlite"}
                end
              '';
            };
      };
  };
}
