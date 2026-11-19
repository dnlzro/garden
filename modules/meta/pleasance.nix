{
  # TODO: Nothing uses this input yet. If something does, consider
  # `git+ssh://git@github.com/dnlzro/pleasance` so other hosts can fetch it
  flake-file.inputs.pleasance = {
    url = "git+file:///Users/daniel/garden/pleasance";
    flake = false;
  };
}
