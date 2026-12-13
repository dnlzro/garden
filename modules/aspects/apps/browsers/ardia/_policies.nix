{
  programs.ardia.defaults = {
    # Updates come from Nix
    SUEnableAutomaticChecks = false;
    SUAutomaticallyUpdate = false;

    # NOTE: Ardia ignores Chromium's enterprise policies. See:
    # https://github.com/ardia-browser/ardia/issues/1091
  };
}
