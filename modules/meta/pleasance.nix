# Pleasance, this flake's private companion flake (see /notes/pleasance.md)
{ inputs, lib, ... }:
{
  flake-file.inputs.pleasance = {
    url = "git+ssh://git@github.com/dnlzro/pleasance";
    flake = false;
  };

  # Skipped if Pleasance has no modules, so the flake still evaluates with it
  # stubbed out (e.g., with `--override-input pleasance path:/var/empty`, as the
  # bootstrap does; see ./bootstrap)
  imports = lib.optionals (inputs ? pleasance && builtins.pathExists "${inputs.pleasance}/modules") (
    import ./_import-modules.nix {
      inherit lib;
      inherit (inputs) import-tree;
    } { dir = "${inputs.pleasance}/modules"; }
  );

  # CI needs a deploy key to fetch Pleasance
  garden.ci.sshKeySecret = "PLEASANCE_DEPLOY_KEY";

  # NOTE: A new host can only fetch Pleasance once agenix has decrypted its
  # deploy key (see core.pleasance-key)
  garden.bootstrap.privateInputs = [ "pleasance" ];
}
