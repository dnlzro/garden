{
  garden.ci.jobs.update = {
    description = "Update flake inputs and packages";
    # Midnight UTC, which in North America is hours before core.comin.nightly
    # deploys at 03:30
    schedule = "0 0 * * *";
    pushes = true;
    run = "nix run .#update -- --push";
  };
}
