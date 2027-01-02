{
  garden.ci.jobs.check = {
    description = "Check the flake";
    # So a broken commit fails here before comin deploys it
    pushBranches = [ "main" ];
    pullRequests = true;
    # Evaluation fetches inputs one at a time, so fetch them all at once first
    run = ''
      nix flake prefetch-inputs
      nix flake check --print-build-logs
    '';
  };
}
