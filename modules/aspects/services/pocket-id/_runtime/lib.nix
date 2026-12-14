# Pocket ID's setup for declarative-runtime, including:
#
# - Which resources we manage
# - How they refer to each other
# - How OpenTofu reaches Pocket ID
#
# NOTE: The options come from the provider's schema, so this only covers what
# the schema doesn't.
#
# Based on declarative-runtime's lldap setup; see:
# https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/services/lldap/lib.nix
{
  pkgs,
  declarative-runtime,
  nix-tf-schema,
  provider,
}:
let
  genlib = import "${declarative-runtime}/modules/lib" { inherit pkgs; };
  tfSchema = import "${declarative-runtime}/modules/lib/tf-schema.nix" {
    inherit pkgs nix-tf-schema;
  };

  providerSource = "pocket-id/pocketid";
  providerVersion = provider.version;
  runtimePrefix = "services.pocket-id.runtime";
  # Pocket ID's static API key, which the provider sends as its API token
  tokenVar = "pocketid_api_token";
  executor = pkgs.opentofu.withPlugins (_: [ provider ]);

  # Pocket ID makes up group IDs, so a client or user names a group by its key
  # here, which becomes the group's ID once it exists
  groupRef = {
    targets = [
      {
        type = "group";
        field = "id";
      }
    ];
    managedOnly = false;
  };

  generated = tfSchema.mkResourceTypes {
    inherit (provider) schema;
    inherit provider runtimePrefix;
    source = providerSource;
    resources = {
      client = {
        nameAttr = "client_id";
        refs.allowed_user_groups = groupRef;
      };
      group = { };
      user = {
        nameAttr = "username";
        refs.groups = groupRef;
      };
    };
    unsupported = {
      application_config = "Pocket ID only has one; use services.pocket-id.settings instead.";
      one_time_access_token = "One-off sign-in links, not something to keep in sync.";
      ldap_sync = "Not tried yet.";
      scim_service_provider = "Not tried yet.";
    };
  };

  pocketIdTfConfig = genlib.mkTfConfig {
    inherit (generated) resourceTypes;
    inherit
      providerSource
      providerVersion
      runtimePrefix
      tokenVar
      ;
    providerName = "pocketid";
    providerBlock = cfg: {
      base_url = cfg.baseUrl;
      api_token = "\${var.${tokenVar}}";
    };
  };
in
{
  inherit pocketIdTfConfig;
  inherit (generated) resourceTypes checks coverage;
  resourceOptions = genlib.resourceOptions generated.resourceTypes;
  mkReconcileService = args: genlib.mkReconcileService (args // { inherit executor tokenVar; });
}
