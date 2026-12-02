{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The keyboard: fast key repeat, Tab navigation everywhere, and no
    auto-correction, smart punctuation, text replacements, accent pop-ups,
    dictation or Globe key action.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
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
        # Globe (fn) key does nothing on its own
        "com.apple.HIToolbox".AppleFnUsageType = 0;
        "com.apple.assistant.support" = {
          # Disable built-in dictation
          "Dictation Enabled" = false;
        };
      };
    };
  };
}
