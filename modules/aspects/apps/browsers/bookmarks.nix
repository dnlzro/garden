{ lib, ... }:
{
  den.attributes.browser-bookmarks = {
    description = ''
      Bookmarks with a keyword, for every browser that takes them. In Zen, type
      `!` and the keyword in the address bar. In Ardia, type the keyword, then
      Space or Tab.
    '';
    type = lib.types.submodule {
      options = {
        name = lib.mkOption { type = lib.types.str; };
        url = lib.mkOption { type = lib.types.str; };
        keyword = lib.mkOption { type = lib.types.str; };
        folder = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
        };
      };
    };
  };

  # NOTE: Pleasance adds more bookmarks at the same path (see
  # `modules/meta/pleasance.nix`).
  den.aspects.apps.browsers.bookmarks = {
    description = ''
      The bookmarks that `apps.browsers.zen` and `apps.browsers.ardia` share.
      Both bring it.
    '';

    browser-bookmarks = [
      {
        name = "TickTick";
        url = "https://ticktick.com/webapp";
        keyword = "tt";
      }
    ];
  };
}
