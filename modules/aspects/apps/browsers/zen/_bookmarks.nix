# Declare bookmarks for the Default profile (other profiles can have their own,
# under `programs.zen-browser.profiles.<name>.bookmarks`):
#
#   settings = [
#     { name = "NixOS"; url = "https://nixos.org"; }
#     {
#       name = "Nix Sites";
#       toolbar = true;
#       bookmarks = [ { name = "wiki"; url = "https://wiki.nixos.org"; } ];
#     }
#   ];
#
# `force` must be true once `settings` isn't empty (Home Manager fails
# otherwise), since the bookmarks are rewritten each time Zen starts, and any
# added in the browser are lost.
#
# NOTE: More (private) bookmarks are added by pleasance, at the same path (see
# modules/meta/pleasance.nix). Lists merge, so they're appended to these.
{
  programs.zen-browser.profiles.Default.bookmarks = {
    force = true;
    settings = [
      {
        name = "TickTick";
        url = "https://ticktick.com/webapp";
        keyword = "!tt";
      }
    ];
  };
}
