{ aspectPath, lib, ... }:
let
  description = ''
    Jujutsu (jj), with the user's identity, commits signed with their SSH key when
    pushed, and a `jj push` alias that runs the repo's pre-push hooks first. Also
    jjui, with `jj push` bound to `x p`.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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

            # Sign with the user's SSH key (see secrets.ssh-keys), only when
            # pushing. jj rewrites commits often, so signing each rewrite
            # would be wasted work.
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

            # jj has no hooks, so `jj push` stands in for `jj git push` with a
            # pre-push hook. It runs the repo's pre-push hooks from
            # .pre-commit-config.yaml first. Repos without one push as usual.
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

          # Surface `jj push` (the alias defined above) in jjui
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
