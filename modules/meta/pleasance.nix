# pleasance, this flake's private companion repo (see /notes/pleasance.md)
{ inputs, lib, ... }:
{
  flake-file.inputs.pleasance = {
    url = "git+ssh://git@github.com/dnlzro/pleasance";
    flake = false;
  };

  # Skipped if pleasance has no modules, so the flake still evaluates with it
  # stubbed out (e.g., with `--override-input pleasance path:/var/empty`, as the
  # bootstrap does; see ./bootstrap)
  imports = lib.optionals (inputs ? pleasance && builtins.pathExists "${inputs.pleasance}/modules") (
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

  # NOTE: A new host can only fetch it once agenix has decrypted its deploy key
  # (see core.pleasance-key)
  garden.bootstrap.privateInputs = [ "pleasance" ];
}
