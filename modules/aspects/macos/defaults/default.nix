# TIP: To find the domain and key behind a setting, change it in System
# Settings while watching with User Defaults Watcher
# (https://adamwulf.gumroad.com/l/user-defaults-watcher)
{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    description = ''
      macOS user defaults, one nested aspect per area (e.g.
      `macos.defaults.dock`). Including this aspect applies none of them;
      include the ones you want. Each includes `macos.defaults.apply`, so
      changes take effect on switch without logging out.

      TIP: To find the domain and key behind a setting, change it in System
      Settings while watching with User Defaults Watcher
      (https://adamwulf.gumroad.com/l/user-defaults-watcher).
    '';
  };
}
