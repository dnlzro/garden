let
  description = ''
    macOS user defaults, with one nested aspect per area, such as
    `macos.defaults.dock`.

    Include one area by name, or `macos.defaults._` for all of them. This
    aspect does nothing on its own.

    To find the domain and key behind a setting, change it in System Settings
    while User Defaults Watcher
    (https://adamwulf.gumroad.com/l/user-defaults-watcher) is running.
  '';
in
{
  den.aspects.macos.defaults = { inherit description; };
}
