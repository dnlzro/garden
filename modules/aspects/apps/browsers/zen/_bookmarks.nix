# Declare the Default profile's bookmarks (other profiles can have their own, at
# `programs.zen-browser.profiles.<name>.bookmarks`):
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
# Home Manager fails unless `force` is true whenever a profile has bookmarks, to
# acknowledge that they replace all others each time Zen starts (i.e., any
# bookmarks added in the browser are lost).
#
# NOTE: More (private) bookmarks are added by pleasance, at the same path (see
# modules/meta/pleasance.nix). Lists merge, so they're appended to these.
{
  programs.zen-browser.profiles.Default.bookmarks = {
    force = true;
    settings = [ ];
  };
}
