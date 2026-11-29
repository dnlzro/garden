# NOTE: Policies apply to all profiles
{
  programs.zen-browser.policies = {
    # Block all AI features except for translations
    AIControls = {
      Default.Value = "blocked";
      Translations.Value = "allowed";
    };
    AutofillAddressEnabled = false;
    AutofillCreditCardEnabled = false;
    # Remove default containers
    Containers = [ ];
    DisableAppUpdate = true;
    # Disable the menus for reporting sites (Submit Feedback, Report Deceptive Site)
    DisableFeedbackCommands = true;
    DisableFirefoxAccounts = true;
    DisableFirefoxStudies = true;
    DisableFormHistory = true;
    DisablePocket = true;
    DisableSetDesktopBackground = true;
    DisableTelemetry = true;
    DisplayBookmarksToolbar = "never";
    # Disable the menu bar (File, Edit, View, etc.)
    DisplayMenuBar = "never";
    DontCheckDefaultBrowser = true;
    EnableTrackingProtection = {
      Value = true;
      Cryptomining = true;
      Fingerprinting = true;
      SuspectedFingerprinting = true;
      Category = "strict";
    };
    # NOTE: This isn't really relevant on Zen (homepage never shows), but I'm neurotic...
    FirefoxHome = {
      Search = false;
      TopSites = false;
      SponsoredTopSites = false;
      Highlights = false;
      Snippets = false;
    };
    FirefoxSuggest = {
      WebSuggestions = false;
      SponsoredSuggestions = false;
      ImproveSuggest = false;
    };
    GenerativeAI.Enabled = false;
    # Start with a blank page
    Homepage.StartPage = "none";
    # Prevent the built-in VPN from being available
    IPProtectionAvailable = false;
    NewTabPage = false;
    # NOTE: No `NoDefaultBookmarks`, since it would stop the declared bookmarks
    # from being imported (Home Manager sets it to false when there are any).
    # They replace the default bookmarks anyway.
    OfferToSaveLogins = false;
    PasswordManagerEnabled = false;
    SearchEngines = {
      PreventInstalls = true;
      Default = "DuckDuckGo";
      # Remove all other default search engines
      Remove = [
        "Google"
        "Bing"
        "eBay"
        "Perplexity"
        "Wikipedia (en)"
      ];
    };
    UserMessaging = {
      ExtensionRecommendations = false;
      FeatureRecommendations = false;
      UrlbarInterventions = false;
      SkipOnboarding = true;
      MoreFromMozilla = false;
      FirefoxLabs = false;
    };
    Preferences = {
      # Don't warn on quit (e.g., when there are still open tabs)
      "browser.warnOnQuit".Value = false;
      # Set toolbar/button placements
      "browser.uiCustomization.state".Value = builtins.toJSON {
        placements = {
          widget-overflow-fixed-list = [ ];
          unified-extensions-area = [ ];
          nav-bar = [
            "back-button"
            "forward-button"
            "stop-reload-button"
            "urlbar-container"
            "unified-extensions-button"
          ];
          TabsToolbar = [ "tabbrowser-tabs" ];
          vertical-tabs = [ ];
          PersonalToolbar = [ "personal-bookmarks" ];
          zen-sidebar-top-buttons = [ ];
          zen-sidebar-foot-buttons = [
            "downloads-button"
            "zen-workspaces-button"
          ];
        };
        # Needs to be set high to apply correctly
        currentVersion = 999;
      };
      # Ctrl+Tab in most-recently-used order
      "browser.ctrlTab.sortByRecentlyUsed".Value = true;
      # Disable PiP overlay/button
      "media.videocontrols.picture-in-picture.video-toggle.enabled".Value = false;
      # Enable search suggestions (auto-complete)
      "browser.search.suggest.enabled".Value = true;
      # Disable some forms of suggestion when typing in URL bar
      "browser.urlbar.suggest.engines".Value = false;
      "browser.urlbar.suggest.history".Value = false;
      "browser.urlbar.suggest.recentsearches".Value = false;
      # Don't automatically disable extensions installed by Nix
      "extensions.autoDisableScopes".Value = 0;
      # Hide download button when empty
      "browser.download.autohideButton".Value = true;
    };
    # NOTE: ExtensionSettings is built from each profile's `addons` (see _addons.nix)
  };
}
