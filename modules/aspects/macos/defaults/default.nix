{ aspectPath, lib, ... }:
let
  description = ''
    macOS user defaults, with one nested aspect per area, such as
    `macos.defaults.dock`.

    To find the domain and key behind a setting, change it in System Settings
    while User Defaults Watcher
    (https://adamwulf.gumroad.com/l/user-defaults-watcher) is running.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath { inherit description; };
}
