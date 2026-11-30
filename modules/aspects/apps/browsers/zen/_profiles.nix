{ config, inputs', ... }:
let
  zen = config.programs.zen-browser;
in
{
  programs.zen-browser.profiles = {
    Default = {
      # NOTE: id of 0 makes a profile the default
      id = 0;

      settings = {
        "zen.welcome-screen.seen" = true;
        "zen.view.compact.enable-at-startup" = true;
        # Remove border around browser
        "zen.theme.content-element-separation" = 0;
        "zen.theme.use-system-colors" = true;
        "zen.tabs.vertical.right-side" = true;
        "zen.tabs.show-newtab-vertical" = false;
        "browser.aboutConfig.showWarning" = false;
        "browser.warnOnQuitShortcut" = false;
        "browser.urlbar.autoFill.adaptiveHistory.enabled" = true;
        "browser.urlbar.autoFill" = false;
        "browser.urlbar.suggest.bookmark" = false;
        "signon.firefoxRelay.feature" = false;
        # Enable Browser Developer Tools (to inspect browser UI)
        "devtools.debugger.remote-enabled" = true;
        "devtools.chrome.enabled" = true;
        # Load chrome/userChrome.css (symlinked below)
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
        # Container tabs jump to the space using that container (e.g., Work)
        "zen.workspaces.force-container-workspace" = true;
      };

      containersForce = true;
      containers = {
        Default = {
          color = "toolbar"; # i.e., grey
          icon = "circle";
          id = 1;
        };
        Work = {
          color = "green";
          icon = "circle";
          id = 2;
        };
      };

      spacesForce = true;
      spaces = {
        Primary = {
          # Generated via `uuidgen`
          id = "6F59FA81-EC4B-4F97-AE32-CC6E88C20C9A";
        };
        Work = {
          id = "E3E7F15F-EFC4-40C6-BDBD-0496FE6732E9";
          container = 2;
        };
      };

      # URL -> space rules, set on each space (`spaces.<name>.routes`). Private
      # ones are added by pleasance.
      # NOTE: Routes are only written while Zen is closed
      spaceRouting.force = true;

      pinsForce = true;
      # Demote to regular tabs instead of deleting
      pinsForceAction = "demote";
      pins = { };

      addons = with inputs'.firefox-addons.packages; [
        {
          package = bitwarden;
          privateBrowsing = true;
        }
        {
          package = ublock-origin;
          privateBrowsing = true;
        }
        {
          package = darkreader;
          privateBrowsing = true;
        }
      ];
    };
    Shopping = {
      id = 1;
    };
  };

  # Symlink, so changes apply without a rebuild (just restart Zen)
  home.file."${zen.profilesPath}/${zen.profiles.Default.path}/chrome/userChrome.css" =
    config.lib.file.mkSymlink ./userChrome.css;
}
