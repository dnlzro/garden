# NOTE: declarative-runtime makes the options from the provider's schema, so
# this file only covers what the schema can't say.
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
  tokenVar = "pocketid_api_token";
  executor = pkgs.opentofu.withPlugins (_: [ provider ]);

  # Pocket ID picks each group's ID, so a client or user names a group by its
  # key in `group`. declarative-runtime turns the key into a reference to the
  # group's `id`, which OpenTofu fills in once Pocket ID has made the group.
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
      api = "Not tried yet.";
      api_client_access = "Not tried yet.";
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
