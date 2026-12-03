# Update the flake's inputs and packages (by running each package's
# passthru.updateScript). See also: `update --help`.
{
  coreutils,
  git,
  gnugrep,
  gnused,
  jq,
  writeShellApplication,
}:
writeShellApplication {
  name = "update";
  meta.description = "Update a flake's inputs and its packages, optionally checking and committing each";
  runtimeInputs = [
    coreutils
    git
    gnugrep
    gnused
    jq
  ];
  runtimeEnv.UPDATE_DISCOVER = "${./discover.nix}";
  text = builtins.readFile ./script.bash;
}
