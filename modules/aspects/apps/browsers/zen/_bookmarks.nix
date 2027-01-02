# Home Manager requires `force` once `settings` isn't empty, because Zen
# replaces its bookmarks with these each time it starts. Bookmarks added in the
# browser are lost.
bookmarks:
{ lib, ... }:
let
  toBookmark = bookmark: {
    inherit (bookmark) name url;
    keyword = "!${bookmark.keyword}";
  };
  inFolder = folder: map toBookmark (lib.filter (b: b.folder == folder) bookmarks);
  folders = lib.unique (lib.filter (f: f != null) (map (b: b.folder) bookmarks));
in
{
  programs.zen-browser.profiles.Default.bookmarks = {
    force = true;
    settings =
      inFolder null
      ++ map (name: {
        inherit name;
        bookmarks = inFolder name;
      }) folders;
  };
}
