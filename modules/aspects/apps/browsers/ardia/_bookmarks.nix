# Adds a `keywords` option, for Zen-style keyword bookmarks:
#
#   programs.ardia.keywords.nix = {
#     name = "NixOS";
#     url = "https://nixos.org";
#   };
#
# Ardia can't declare bookmarks, so each keyword becomes an address bar
# provider with one row instead. Type the keyword, then Space (or Tab) and
# Return. Ardia keeps `!` for DuckDuckGo-style bangs, so keywords can't use it.
#
# NOTE: More (private) keywords are added by pleasance, at the same path (see
# modules/meta/pleasance.nix). Attrsets merge, so they're added to these.
{ config, lib, ... }:
let
  inherit (lib) mkOption types;

  keywordModule = {
    options = {
      name = mkOption {
        type = types.str;
        description = "Title of the keyword's row.";
      };
      url = mkOption {
        type = types.str;
        description = "An http or https URL.";
      };
    };
  };
in
{
  options.programs.ardia.keywords = mkOption {
    type = types.attrsOf (types.submodule keywordModule);
    default = { };
    description = "Keyword bookmarks, keyed by keyword.";
  };

  config.programs.ardia = {
    settings.omniboxProviders = lib.mapAttrsToList (keyword: bookmark: {
      inherit keyword;
      title = bookmark.name;
      rows = [
        {
          title = bookmark.name;
          inherit (bookmark) url;
        }
      ];
    }) config.programs.ardia.keywords;

    keywords.tt = {
      name = "TickTick";
      url = "https://ticktick.com/webapp";
    };
  };
}
