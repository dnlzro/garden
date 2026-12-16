# Connects Pangolin to declarative-runtime, which turns Nix options into
# OpenTofu config and applies it. This file says:
#
# - Which kinds of things in Pangolin we manage (the organization, sites,
#   resources, targets, resource rules, private resources, machine clients,
#   and which clients can reach which private resources)
# - How targets, rules, private resources and client access point at their
#   site, resource or client
# - How OpenTofu connects and signs in to Pangolin
#
# NOTE: The Nix options themselves are made from the OpenTofu provider's own
# list of settings (its schema). This file only adds what that list can't
# tell us.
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
  inherit (pkgs) lib;
  genlib = import "${declarative-runtime}/modules/lib" { inherit pkgs; };
  tfSchema = import "${declarative-runtime}/modules/lib/tf-schema.nix" {
    inherit pkgs nix-tf-schema;
  };

  providerSource = "stackopshq/pangolin";
  providerVersion = provider.version;
  runtimePrefix = "services.pangolin.runtime";
  # Name of the OpenTofu variable holding the API key that OpenTofu signs in
  # to Pangolin with, in the format <ID>.<secret>
  tokenVar = "pangolin_api_key";
  executor = pkgs.opentofu.withPlugins (_: [ provider ]);

  # A target has to say which site and which resource it belongs to. Pangolin
  # gives each site and resource a number when it creates it, so we can't know
  # those numbers in Nix. Instead, a target uses the name the site or resource
  # has in Nix (like site_id = "home"), and OpenTofu swaps in Pangolin's number
  # when it applies. Only sites and resources declared in Nix can be named.
  refTo = type: {
    targets = [
      {
        inherit type;
        field = "id";
      }
    ];
    managedOnly = true;
  };

  notTried = "Not tried yet.";

  # OpenTofu's name for the org
  #
  # NOTE: It's always the same, whatever the org's ID, so changing the ID counts
  # as replacing the org, which prevent_destroy (see pangolinTfConfig) refuses
  orgLabel = "this";

  # Makes an OpenTofu expression that reads one setting out of a file held in
  # the OpenTofu variable `var`. If the file has a line like NAME=value, it
  # gives the value. If not, it gives the whole file. That way, OpenTofu can
  # take the API key straight from Pangolin's own environment file, and a Newt
  # secret from Newt's. This avoids needing extra copies of those secrets.
  fromEnvFile = name: var: ''trimspace(try(regex("(?m)^${name}=(.*)$", ${var})[0], ${var}))'';

  # For a setting given as a file (like newt_secretFile), declarative-runtime
  # loads the file into an OpenTofu variable, then puts a reference to that
  # variable in the config, like "${var.<name>}". This gets "var.<name>" back
  # out of the reference (or null).
  varOf =
    ref:
    let
      found = if lib.isString ref then builtins.match "[$][{](var[.][A-Za-z0-9_]+)}" ref else null;
    in
    if found == null then null else lib.head found;

  generated = tfSchema.mkResourceTypes {
    inherit (provider) schema;
    inherit provider runtimePrefix;
    source = providerSource;
    resources = {
      # NOTE: Don't set docker_socket_enabled (default = true). Pangolin only
      # accepts it when updating a site, not when creating one, so the provider
      # leaves it out when it creates a site. If Nix were to ask for anything
      # other than the default, the new site doesn't match, and OpenTofu stops
      # with an error.
      org.nameAttr = null;
      site = { };
      resource = { };
      target.refs = {
        resource_id = refTo "resource";
        site_id = refTo "site";
      };
      # A rule on a resource, e.g. letting anyone reach one path
      resource_rule.refs.resource_id = refTo "resource";
      # A private resource, which only Pangolin's clients can reach
      site_resource.refs.site_id = refTo "site";
      # A machine client, i.e. a device running Pangolin's CLI with its own ID
      # and secret rather than someone's account
      client = { };
      # Lets a machine client reach a private resource
      site_resource_client.refs = {
        site_resource_id = refTo "site_resource";
        client_id = refTo "client";
      };
    };
    unsupported = {
      api_key = "Would manage the API keys that OpenTofu itself signs in with.";
      api_key_actions = "Would manage the API keys that OpenTofu itself signs in with.";
      idp = notTried;
      idp_org = notTried;
      invitation = "One-off invitations by email.";
      org_idp = notTried;
      resource_access_token = notTried;
      resource_header_auth = notTried;
      resource_password = notTried;
      resource_pincode = notTried;
      resource_role = notTried;
      resource_user = notTried;
      resource_whitelist = notTried;
      role = notTried;
      role_user = notTried;
      site_resource_role = notTried;
      site_resource_user = notTried;
      user = notTried;
      user_role = notTried;
    };
  };

  baseTfConfig = genlib.mkTfConfig {
    inherit (generated) resourceTypes;
    inherit
      providerSource
      providerVersion
      runtimePrefix
      tokenVar
      ;
    providerName = "pangolin";
    providerBlock = cfg: {
      url = cfg.baseUrl;
      api_key = "\${${fromEnvFile "PANGOLIN_ROOT_API_KEY" "var.${tokenVar}"}}";
      org_id = cfg.org.${orgLabel}.org_id;
    };
  };

  # The finished OpenTofu config. On top of what declarative-runtime makes...
  #
  # - There's exactly one org, cfg.org, rather than an attribute set of them.
  # - OpenTofu refuses to delete or replace the org, since Pangolin would
  #   delete everything in it too.
  # - Sites, resources and clients wait for the org.
  # - A site's newt_secretFile can be Newt's whole environment file, not just
  #   the secret (OpenTofu picks the NEWT_SECRET line out; see fromEnvFile).
  #   Likewise, a client's secretFile can be the CLI's environment file
  #   (PANGOLIN_CLIENT_SECRET).
  pangolinTfConfig =
    cfg:
    let
      tf = baseTfConfig (cfg // { org.${orgLabel} = cfg.org; });
      inOrg = lib.mapAttrs (_: _: { depends_on = [ "pangolin_org.${orgLabel}" ]; });
      fromNewtEnv =
        site:
        let
          var = varOf (site.newt_secret or null);
        in
        lib.optionalAttrs (var != null) { newt_secret = "\${${fromEnvFile "NEWT_SECRET" var}}"; };
      fromCliEnv =
        client:
        let
          var = varOf (client.secret or null);
        in
        lib.optionalAttrs (var != null) { secret = "\${${fromEnvFile "PANGOLIN_CLIENT_SECRET" var}}"; };
      sites = tf.config.resource.pangolin_site or { };
      resources = tf.config.resource.pangolin_resource or { };
      clients = tf.config.resource.pangolin_client or { };
    in
    tf
    // {
      config = lib.recursiveUpdate tf.config {
        resource = {
          pangolin_org.${orgLabel}.lifecycle.prevent_destroy = true;
        }
        // lib.optionalAttrs (sites != { }) {
          pangolin_site = lib.recursiveUpdate (inOrg sites) (lib.mapAttrs (_: fromNewtEnv) sites);
        }
        // lib.optionalAttrs (resources != { }) { pangolin_resource = inOrg resources; }
        // lib.optionalAttrs (clients != { }) {
          pangolin_client = lib.recursiveUpdate (inOrg clients) (lib.mapAttrs (_: fromCliEnv) clients);
        };
      };
    };

in
{
  inherit orgLabel pangolinTfConfig tokenVar;
  inherit (generated) resourceTypes checks coverage;
  resourceOptions = genlib.resourceOptions generated.resourceTypes;
  mkReconcileService = args: genlib.mkReconcileService (args // { inherit executor tokenVar; });
}
