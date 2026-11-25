{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { identity, pkgs, ... }:
      {
        programs.jujutsu = {
          enable = true;

          settings = {
            user = {
              inherit (builtins.head identity) name email;
            };

            # jj has no hooks, so `jj push` is a shortcut for `jj git push` with
            # a pre-push hook. It runs the repo's pre-push hooks from
            # .pre-commit-config.yaml. Repos without that still push as usual.
            aliases.push = [
              "util"
              "exec"
              "--"
              (lib.getExe pkgs.jj-pre-push)
              "push"
            ];
          };
        };

        programs.jjui = {
          enable = true;

          # Surface `jj push` (the alias defined above) in jjui too
          settings = {
            actions = [
              {
                name = "jj-push";
                lua = ''
                  jj_async("push")
                  revisions.refresh()
                '';
              }
              {
                name = "jj-push-selected";
                lua = ''
                  jj_async("push", "-r", context.commit_id())
                  revisions.refresh()
                '';
              }
            ];
            bindings = [
              {
                action = "jj-push";
                seq = [
                  "x"
                  "p"
                ];
                scope = "revisions";
                desc = "jj push";
              }
              {
                action = "jj-push-selected";
                seq = [
                  "x"
                  "P"
                ];
                scope = "revisions";
                desc = "jj push selected bookmark(s)";
              }
            ];
          };
        };
      };
  };
}
