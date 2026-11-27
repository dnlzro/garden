# Daily unattended update of flake inputs and local packages, each committed
# straight to main once `nix flake check` passes (see pkgs/by-name/update)
{
  garden.ci.jobs.update = {
    description = "Update flake inputs and packages";
    # Overnight, well before core.comin.nightly pulls at 03:30. Off the hour,
    # since GitHub delays (or drops) scheduled runs most at the top of it.
    schedule = "17 1 * * *";
    timezone = "America/Toronto";
    pushes = true;
    run = "nix run .#update -- --push";
  };
}
