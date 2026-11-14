{
  den.aspects.darwin.system-defaults.preferences.inputs = {
    homeManager = {
      targets.darwin.defaults = {
        NSGlobalDomain = {
          # Disable default text replacements
          NSUserDictionaryReplacementItems = [ ];
          # Disable accent character pop-up on key hold
          ApplePressAndHoldEnabled = false;
          # Key repeat rate
          KeyRepeat = 2;
          # Delay until key repeats
          InitialKeyRepeat = 15;
          # Enable full keyboard navigation (with Tab / Shift+Tab)
          AppleKeyboardUIMode = 2;
          # Disable all forms of keyboard auto-correction and suggestion
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticInlinePredictionEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSSmartReplyEnabled = false;
          WebAutomaticSpellingCorrectionEnabled = false;
          NSAutomaticDashSubstitutionEnabled = false;
          NSAutomaticQuoteSubstitutionEnabled = false;
        };
        "com.apple.assistant.support" = {
          # Disable built-in dictation
          "Dictation Enabled" = false;
        };
      };
    };
  };
}
