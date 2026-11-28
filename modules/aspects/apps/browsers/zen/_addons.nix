# Adds an `addons` option to each profile, so an extension and its settings
# are declared together, in one entry:
#
#   programs.zen-browser.profiles.Default.addons = with firefox-addons; [
#     { package = bitwarden; privateBrowsing = true; }
#     { package = ublock-origin; area = "nav-bar"; }
#   ];
#
# Otherwise, each extension is spread over three options: the profile's
# `extensions.packages` and `extensionButtons`, and the `ExtensionSettings`
# policy (keyed by addon ID).
#
# NOTE: The policy applies to the whole app. It doesn't install anything, so
# other profiles are unaffected, but every profile must agree on an
# extension's settings.
{ config, lib, ... }:
let
  inherit (lib) mkOption types;

  addonModule = {
    options = {
      package = mkOption {
        type = types.package;
        description = "An extension package with an `addonId` (e.g., from `firefox-addons`).";
      };
      privateBrowsing = mkOption {
        type = types.bool;
        default = false;
        description = "Whether the extension runs in private windows.";
      };
      area = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "nav-bar";
        description = ''
          Toolbar area for the extension's button. `null` leaves it to Zen,
          which puts it in the extensions panel.
        '';
      };
    };
  };

  profileModule =
    { config, ... }:
    {
      options.addons = mkOption {
        type = types.listOf (types.submodule addonModule);
        default = [ ];
        description = "Extensions to install in this profile.";
      };

      config = {
        extensions.packages = map (addon: addon.package) config.addons;
        extensionButtons = lib.mapAttrs (_: map (addon: addon.package.addonId)) (
          lib.groupBy (addon: addon.area) (lib.filter (addon: addon.area != null) config.addons)
        );
      };
    };
in
{
  options.programs.zen-browser.profiles = mkOption {
    type = types.attrsOf (types.submodule profileModule);
  };

  # NOTE: Each addon gets its own definition, so if profiles disagree on a
  # setting, Nix fails with a conflict instead of quietly picking one
  config.programs.zen-browser.policies.ExtensionSettings = lib.mkMerge (
    lib.concatMap (
      profile:
      map (addon: {
        ${addon.package.addonId}.private_browsing = addon.privateBrowsing;
      }) profile.addons
    ) (lib.attrValues config.programs.zen-browser.profiles)
  );
}
