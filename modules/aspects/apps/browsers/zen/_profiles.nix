{ config, inputs', ... }:
let
  zen = config.programs.zen-browser;
in
{
  programs.zen-browser.profiles = {
    Default = {
      id = 0;
      isDefault = true;

      settings = {
        "zen.welcome-screen.seen" = true;
        "zen.view.compact.enable-at-startup" = true;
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
        # Enable the Browser Toolbox, to inspect Zen's own UI
        "devtools.debugger.remote-enabled" = true;
        "devtools.chrome.enabled" = true;
        # Load chrome/userChrome.css (symlinked below)
        "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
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
        Primary = { };
        Work = {
          container = 2;
        };
      };

      spaceRouting.force = true;

      pinsForce = true;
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
        {
          package = readeck;
        }
      ];
    };
    Shopping = {
      id = 1;
    };
  };

  home.file."${zen.profilesPath}/${zen.profiles.Default.path}/chrome/userChrome.css" =
    config.lib.file.mkSymlink ./userChrome.css;
}
