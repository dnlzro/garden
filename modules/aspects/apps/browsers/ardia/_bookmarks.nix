# NOTE: Pleasance adds more keywords at the same path (see
# `modules/meta/pleasance.nix`).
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
    example = {
      nix = {
        name = "NixOS";
        url = "https://nixos.org";
      };
    };
    description = ''
      Keyword bookmarks, like Zen's, keyed by keyword. Ardia can't declare
      bookmarks, so each keyword becomes an address bar provider with one row.
      Type the keyword, then Space or Tab, then Return. A keyword is 1 to 32
      characters, with no spaces or any of `/ ? # : @ . !`.
    '';
  };

  # Ardia skips a keyword that breaks its rule, with only a toast
  config.assertions = map (keyword: {
    assertion = builtins.match "[^[:space:]/?#:@.!]{1,32}" keyword != null;
    message = "programs.ardia.keywords.${keyword}: a keyword is 1 to 32 characters, with no spaces or any of / ? # : @ . !";
  }) (lib.attrNames config.programs.ardia.keywords);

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
