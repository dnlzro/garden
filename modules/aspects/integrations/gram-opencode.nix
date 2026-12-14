{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Lets OpenCode read the open file and selection from Gram.

    Included by both apps.gram and apps.ai.opencode, but only applies when a user
    has both.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, user, ... }:
      {
        # OpenCode can only read editor state (open file, selection) from Zed
        # when ZED_TERM=true. Gram is a Zed fork with the same database schema,
        # so it can support the same editor integration as long as we set the
        # right environment variables.
        #
        # NOTE: Gram only saves selections when `restore_on_startup` isn't set
        # to "empty_tab"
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
