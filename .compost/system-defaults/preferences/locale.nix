{
  den.aspects.darwin.system-defaults.preferences.locale = {
    homeManager = {
      targets.darwin.defaults = {
        "NSGlobalDomain" = {
          # Make Monday the first day of the week
          AppleFirstWeekday.gregorian = 2;
          AppleICUDateFormatStrings = {
            "1" = "y-MM-dd"; # ISO date format
          };
          AppleICUNumberSymbols = {
            "0" = "."; # Decimal separator
            "1" = ","; # Grouping (thousands) separator
            "10" = "."; # Currency decimal separator
            "17" = ","; # Currency grouping (thousands) separator
          };
          # Use metric units
          AppleMeasurementUnits = "Centimeters";
          AppleMetricUnits = true;
          # Use Canadian English language/locale
          AppleLocale = "en_CA";
          AppleLanguages = [ "en-CA" ];
        };
        "com.apple.dock".region = "CA";
      };
    };
  };
}
