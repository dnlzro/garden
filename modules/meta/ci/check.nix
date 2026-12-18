{
  garden.ci.jobs.check = {
    description = "Check the flake";
    # So a broken commit fails here before comin deploys it
    pushBranches = [ "main" ];
    pullRequests = true;
    run = "nix flake check --print-build-logs";
  };
}
