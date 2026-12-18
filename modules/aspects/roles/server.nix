{ den, ... }:
{
  den.aspects.roles.server = {
    description = ''
      A headless NixOS machine that you reach over SSH. It deploys itself from
      this flake's main branch, and lets `nh` show package diffs when you deploy
      to it by hand.
    '';

    includes = with den.aspects; [
      core.comin
      core.sshd
      apps.dix
    ];
  };
}
