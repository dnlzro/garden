{
  den,
  ...
}:
{
  den.aspects.macos.defaults.locale = {
    description = ''
      Canadian English, with metric units, 24-hour time, ISO dates
      (`2026-12-31`), and weeks that start on Monday.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        NSGlobalDomain = {
          # Make Monday the first day of the week
          AppleFirstWeekday.gregorian = 2;
          AppleICUForce24HourTime = true;
          AppleICUDateFormatStrings = {
            "1" = "y-MM-dd"; # Short date format, ISO 8601 style
          };
          AppleICUNumberSymbols = {
            "0" = "."; # Decimal separator
            "1" = ","; # Grouping (thousands) separator
            "10" = "."; # Currency decimal separator
            "17" = ","; # Currency grouping (thousands) separator
          };
          AppleMeasurementUnits = "Centimeters";
          AppleMetricUnits = true;
          AppleLocale = "en_CA";
          AppleLanguages = [ "en-CA" ];
        };
        "com.apple.dock".region = "CA";
      };
    };
  };
}
