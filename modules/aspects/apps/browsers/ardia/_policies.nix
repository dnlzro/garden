{
  programs.ardia.defaults = {
    # Updates come from Nix
    SUEnableAutomaticChecks = false;
    SUAutomaticallyUpdate = false;

    # NOTE: Ardia doesn't load Chromium's enterprise policies on macOS. See
    # https://github.com/ardia-browser/ardia/issues/1091
  };
}
