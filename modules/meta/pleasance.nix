# pleasance, this flake's private companion repo (see /notes/pleasance.md)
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
