{ lib, ... }:
{
  den.aspects.apps.jj = {
    description = ''
      Jujutsu (`jj`), a version-control tool that works on Git repos, with
      jjui. It uses your name and email from your `identity`, signs commits with
      your SSH key when you push them, and `jj push` runs the repo's pre-push
      hooks first.
    '';

    homeManager =
      {
        config,
        identity,
        pkgs,
        user,
        ...
      }:
      let
        inherit (builtins.head identity) name email;
      in
      {
        programs.jujutsu = {
          enable = true;

          settings = {
            user = { inherit name email; };

            # Sign commits when pushing them, not each time jj rewrites them.
            # jj rewrites commits often, so signing each rewrite would be
            # wasted work.
            signing = {
              behavior = "drop";
              backend = "ssh";
              key = config.age.secrets.ssh-key.path;
              backends.ssh = {
                program = lib.getExe' pkgs.openssh "ssh-keygen";
                allowed-signers = toString (
                  pkgs.writeText "allowed_signers" "${email} ${builtins.readFile user.keys.ssh.pub}"
                );
              };
            };
            revsets.git-sign-on-push = "~signed() & mine()";

            # jj has no hooks, so `jj push` runs the repo's pre-push hooks from
            # `.pre-commit-config.yaml`, then `jj git push`. Repos without that
            # file push as usual.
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
