# Adds services.pocket-id.runtime for declaring Pocket ID's clients, groups,
# and users in Nix. Once Pocket ID is up, a service applies them with OpenTofu.
#
# Based on declarative-runtime's lldap setup; see:
# https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/services/lldap/module.nix
sources:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  pocket-id = config.services.pocket-id;
  cfg = pocket-id.runtime;
  tflib = import ./lib.nix (sources // { inherit pkgs; });
  tf = tflib.pocketIdTfConfig cfg;
in
{
  options.services.pocket-id.runtime = {
    enable = mkEnableOption "declarative Pocket ID clients, groups, and users, applied with OpenTofu";

    baseUrl = mkOption {
      type = types.str;
      default = "http://localhost:${toString (pocket-id.settings.PORT or 1411)}";
      defaultText = literalExpression ''"http://localhost:''${toString (config.services.pocket-id.settings.PORT or 1411)}"'';
      description = "URL the provider reaches Pocket ID at.";
    };

    tokenFile = mkOption {
      type = types.nullOr types.str;
      default =
        if pocket-id.credentials ? STATIC_API_KEY then
          toString pocket-id.credentials.STATIC_API_KEY
        else
          null;
      defaultText = literalExpression "config.services.pocket-id.credentials.STATIC_API_KEY or null";
      description = "Path to Pocket ID's static API key.";
    };
  }
  // tflib.resourceOptions;

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = pocket-id.enable;
        message = "services.pocket-id.runtime requires services.pocket-id.enable = true.";
      }
      {
        assertion = cfg.tokenFile != null;
        message = "services.pocket-id.runtime requires an API key: set services.pocket-id.credentials.STATIC_API_KEY or services.pocket-id.runtime.tokenFile.";
      }
    ];

    systemd.services.declarative-pocket-id = tflib.mkReconcileService {
      name = "declarative-pocket-id";
      tfConfig = tf.config;
      inherit (tf) credentials;
      afterUnits = [ "pocket-id.service" ];
      healthUrl = "${cfg.baseUrl}/healthz";
      inherit (cfg) tokenFile;
      inherit (pocket-id) user group;
      stateDir = toString pocket-id.dataDir;
    };
  };
}
