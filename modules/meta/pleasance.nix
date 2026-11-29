# pleasance is this flake's private companion repo (see /notes/pleasance.md).
# Its `modules` directory is laid out like this flake's, and imported the same
# way, so a private aspect file adds to the public aspect at the same path.
# For example, pleasance's `modules/aspects/apps/browsers/zen/default.nix`
# adds to `den.aspects.apps.browsers.zen`. (Strictly, it defines
# `den.aspects.pleasance.apps.browsers.zen`, which the public aspect includes;
# see the NOTE in ./_import-modules.nix.)
#
# NOTE: Changes to pleasance only apply once they're pushed and the input is
# updated (`nix flake update pleasance`). To try out local changes first,
# use `--override-input pleasance path:$PWD/pleasance`. (`git+file:` won't
# do, since it only sees what's in Git's index, which jj doesn't update.)
{ inputs, lib, ... }:
{
  flake-file.inputs.pleasance = {
    url = "git+ssh://git@github.com/dnlzro/pleasance";
    flake = false;
  };

  imports = lib.optionals (inputs ? pleasance) (
    import ./_import-modules.nix
      {
        inherit lib;
        inherit (inputs) import-tree;
      }
      {
        dir = "${inputs.pleasance}/modules";
        # See the NOTE in ./_import-modules.nix
        namespace = "pleasance";
      }
  );

  # CI needs a deploy key to fetch the private repo
  garden.ci.sshKeySecret = "PLEASANCE_DEPLOY_KEY";
}
