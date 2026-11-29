# Declare bookmarks for the Default profile:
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
# `force` must be true once `settings` isn't empty, because the bookmarks are
# rewritten on each rebuild and any bookmarks added in the browser are lost.
#
# NOTE: More (private) bookmarks are added by pleasance, at the same path (see
# modules/meta/pleasance.nix). Lists merge, so they're appended to these.
{
  programs.zen-browser.profiles.Default.bookmarks = {
    force = true;
    settings = [ ];
  };
}
