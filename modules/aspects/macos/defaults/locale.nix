{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The locale: Canadian English, metric units, 24-hour time, ISO dates, and weeks
    starting on Monday.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        NSGlobalDomain = {
          # Make Monday the first day of the week
          AppleFirstWeekday.gregorian = 2;
          # 24-hour time
          AppleICUForce24HourTime = true;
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
