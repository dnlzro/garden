{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    A read-only deploy key for pleasance (see /notes/pleasance.md), so that root
    can fetch it on any host (e.g., for `sudo nixos-rebuild`, or comin). Users
    fetch it with their own SSH keys, as before.

    It's one key, rekeyed for every host. Must be added to pleasance as a deploy
    key (read-only); e.g.,

      gh repo deploy-key add modules/aspects/core/pleasance-key/ssh-key.pub \
        --repo dnlzro/pleasance --title hosts

    NOTE: GitHub doesn't allow a deploy key on more than one repo, so this is a
    separate key from core.comin's (which is for this repo).
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.core.github-known-hosts ];

    os =
      { config, ... }:
      {
        age.secrets.pleasance-ssh-key = {
          rekeyFile = ./ssh-key.age;
          generator.script = "ssh-key";
          settings.comment = "garden-pleasance";
        };

        # Only for root, so users' own keys are still the ones they use
        programs.ssh.extraConfig = ''
          Match host github.com localuser root
            IdentityFile ${config.age.secrets.pleasance-ssh-key.path}
        '';
      };
  };
}
