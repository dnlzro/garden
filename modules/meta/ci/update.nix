# Daily unattended update of flake inputs and local packages, each committed
# straight to main once `nix flake check` passes (see pkgs/by-name/update)
{
  garden.ci.jobs.update = {
    description = "Update flake inputs and packages";
    # 06:00 UTC: 01:00/02:00 in Toronto, ahead of the hosts' nightly upgrade
    schedule = "0 6 * * *";
    pushes = true;
    run = "nix run .#update -- --push";
  };
}
