# Home Manager requires `force` once `settings` isn't empty, because Zen
# replaces its bookmarks with these each time it starts. Bookmarks added in the
# browser are lost.
#
# NOTE: Pleasance adds more bookmarks at the same path (see
# `modules/meta/pleasance.nix`).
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
