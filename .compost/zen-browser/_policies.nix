# NOTE: Policies apply to all profiles
{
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
  NoDefaultBookmarks = true;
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
      seen = [
        "ublock0_raymondhill_net-browser-action"
        "_446900e4-71c2-419f-a6a7-df9c091e268b_-browser-action"
      ];
      # Needs to be set high to apply correctly
      currentVersion = 999;
    };
    # Ctrl+Tab in most-recently-used order
    "browser.ctrlTab.sortByRecentlyUsed".Value = true;
    # Disable PiP overlay/button
    "media.videocontrols.picture-in-picture.video-toggle.enabled".Value = false;
    # Enable search suggestions (auto-complete)
    "browser.search.suggest.enabled" = true;
    # Disable some forms of suggestion when typing in URL bar
    "browser.urlbar.suggest.engines".Value = false;
    "browser.urlbar.suggest.history".Value = false;
    "browser.urlbar.suggest.recentsearches".Value = false;
    # Don't automatically disable installed extensions
    "extensions.autoDisableScopes".Value = 0;
    # Hide download button when empty
    "browser.download.autohideButton".Value = true;
  };
  # TODO: ExtensionSettings (see https://mozilla.github.io/policy-templates/#extensionsettings)
  # TODO: Quirk for configuring all extension stuff in one place
  ExtensionSettings = {
    # Bitwarden
    "{446900e4-71c2-419f-a6a7-df9c091e268b}".private_browsing = true;
    "uBlock0@raymondhill.net".private_browsing = true;
  };
}
