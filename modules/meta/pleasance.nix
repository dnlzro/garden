# Pleasance, this flake's private companion flake (see /docs/pleasance.md)
{ inputs, lib, ... }:
let
  hasModules = inputs ? pleasance && builtins.pathExists "${inputs.pleasance}/modules";
in
{
  flake-file.inputs.pleasance = {
    url = "git+ssh://git@github.com/dnlzro/pleasance";
    flake = false;
  };

  # Imported like this flake's own modules, so a Private aspect adds to the
  # public aspect it names. Skipped if Pleasance has no modules, so the flake
  # still evaluates with it stubbed out (e.g., with
  # `--override-input pleasance path:/var/empty`, as the bootstrap does; see
  # ./bootstrap)
  imports = lib.optional hasModules (inputs.import-tree "${inputs.pleasance}/modules");

  garden.aspectDirectories = lib.optional hasModules "${inputs.pleasance}/modules/aspects";

  garden.optionalInputs.pleasance = {
    available = hasModules;
    leavesOut = lib.mkBefore [ "Pleasance's private aspects" ];
  };

  # CI needs a deploy key to fetch Pleasance
  garden.ci.sshKeySecret = "PLEASANCE_DEPLOY_KEY";

  # NOTE: A new host can only fetch Pleasance once agenix has decrypted its
  # deploy key (see core.pleasance-key)
  garden.bootstrap.privateInputs = [ "pleasance" ];
}
