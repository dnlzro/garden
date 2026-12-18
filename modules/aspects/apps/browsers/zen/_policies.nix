# NOTE: Policies apply to all profiles
{
  programs.zen-browser.policies = {
    AIControls = {
      Default.Value = "blocked";
      Translations.Value = "allowed";
    };
    AutofillAddressEnabled = false;
    AutofillCreditCardEnabled = false;
    Containers = [ ];
    DisableAppUpdate = true;
    DisableFeedbackCommands = true;
    DisableFirefoxAccounts = true;
    DisableFirefoxStudies = true;
    DisableFormHistory = true;
    DisablePocket = true;
    DisableSetDesktopBackground = true;
    DisableTelemetry = true;
    DisplayBookmarksToolbar = "never";
    DisplayMenuBar = "never";
    DontCheckDefaultBrowser = true;
    EnableTrackingProtection = {
      Value = true;
      Cryptomining = true;
      Fingerprinting = true;
      SuspectedFingerprinting = true;
      Category = "strict";
    };
    # Zen never shows Firefox Home, so this is only a fallback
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
    Homepage.StartPage = "none";
    IPProtectionAvailable = false;
    NewTabPage = false;
    # NOTE: Home Manager sets `NoDefaultBookmarks` to false, because it also
    # stops Zen from importing the declared bookmarks. Those replace the
    # default bookmarks anyway.
    OfferToSaveLogins = false;
    PasswordManagerEnabled = false;
    SearchEngines = {
      PreventInstalls = true;
      Default = "DuckDuckGo";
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
      "browser.warnOnQuit".Value = false;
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
        # Firefox migrates saved placements whose `currentVersion` is older
        # than its own, and adds any button introduced since. A high number
        # skips that.
        currentVersion = 999;
      };
      "browser.ctrlTab.sortByRecentlyUsed".Value = true;
      "media.videocontrols.picture-in-picture.video-toggle.enabled".Value = false;
      "browser.search.suggest.enabled".Value = true;
      "browser.urlbar.suggest.engines".Value = false;
      "browser.urlbar.suggest.history".Value = false;
      "browser.urlbar.suggest.recentsearches".Value = false;
      # Don't automatically disable extensions installed by Nix
      "extensions.autoDisableScopes".Value = 0;
      "browser.download.autohideButton".Value = true;
    };
  };
}
