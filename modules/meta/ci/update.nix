# Daily unattended update of flake inputs and local packages, each committed
# straight to main once `nix flake check` passes (see pkgs/by-name/update)
{
  garden.ci.jobs.update = {
    description = "Update flake inputs and packages";
    # Runs overnight, well before core.comin.nightly pulls at 03:30
    schedule = "0 0 * * *";
    pushes = true;
    run = "nix run .#update -- --push";
  };
}
