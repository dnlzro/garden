{
  den,
  ...
}:
{
  den.aspects.macos.defaults.keyboard = {
    description = ''
      The keyboard: a fast key repeat (instead of the accent pop-up), full
      keyboard navigation, no autocorrect, auto-capitalization, or smart
      punctuation, and the Globe (fn) key and dictation turned off.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        NSGlobalDomain = {
          NSUserDictionaryReplacementItems = [ ];
          # Disable accent character pop-up on key hold
          ApplePressAndHoldEnabled = false;
          KeyRepeat = 2;
          InitialKeyRepeat = 15;
          # Enable full keyboard navigation (with Tab / Shift+Tab)
          AppleKeyboardUIMode = 2;
          NSAutomaticCapitalizationEnabled = false;
          NSAutomaticInlinePredictionEnabled = false;
          NSAutomaticPeriodSubstitutionEnabled = false;
          NSAutomaticSpellingCorrectionEnabled = false;
          NSSmartReplyEnabled = false;
          WebAutomaticSpellingCorrectionEnabled = false;
          NSAutomaticDashSubstitutionEnabled = false;
          NSAutomaticQuoteSubstitutionEnabled = false;
        };
        # Globe (fn) key does nothing on its own
        "com.apple.HIToolbox".AppleFnUsageType = 0;
        "com.apple.assistant.support" = {
          "Dictation Enabled" = false;
        };
      };
    };
  };
}
