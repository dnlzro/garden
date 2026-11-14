{ firefox-addons, ... }: {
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
      # Enable Browser Developer Tools (to inspect browser UI)
      "devtools.debugger.remote-enabled" = true;
      "devtools.chrome.enabled" = true;
    };

    containersForce = true;
    containers.Work = {
      color = "toolbar"; # i.e., grey
      icon = "circle";
      id = 1;
    };

    spacesForce = true;
    spaces = {
      Primary = {
        # Generated via `uuidgen`
        id = "6F59FA81-EC4B-4F97-AE32-CC6E88C20C9A";
      };
      Work = {
        id = "E3E7F15F-EFC4-40C6-BDBD-0496FE6732E9";
        container = 1;
      };
    };

    pinsForce = true;
    # Demote to regular tabs instead of deleting
    pinsForceAction = "demote";
    pins = { };

    extensions = {
      packages = with firefox-addons; [
        bitwarden
        ublock-origin
      ];
    };

    userChrome = builtins.readFile ./userChrome.css;
  };
  Shopping = {
    id = 1;
  };
}
