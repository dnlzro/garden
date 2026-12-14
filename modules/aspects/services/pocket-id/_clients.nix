{ config, lib, ... }:
let
  inherit (lib) mkOption types;

  clientModule =
    { name, ... }:
    {
      options = {
        id = mkOption {
          type = types.str;
          default = name;
          description = "Client ID. Must be unique.";
        };
        name = mkOption {
          type = types.str;
          description = "Name shown to users.";
        };
        callbackURLs = mkOption {
          type = types.listOf types.str;
          description = "URLs that Pocket ID may send users back to after they sign in.";
        };
        public = mkOption {
          type = types.bool;
          default = false;
          description = "Whether the client has no secret, like an app on a phone.";
        };
        secretFile = mkOption {
          type = types.nullOr types.path;
          default = null;
          description = ''
            File with the client secret (at least 16 printable ASCII
            characters). Every client needs one, unless it's public.
          '';
        };
        pkce = mkOption {
          type = types.bool;
          default = true;
          description = "Whether the client must use PKCE.";
        };
      };
    };
in
{
  options.services.pocket-id.clients = mkOption {
    type = types.attrsOf (types.submodule clientModule);
    default = { };
    description = ''
      OIDC clients in Pocket ID, from the pocket-id-clients quirk. Clients
      made in Pocket ID itself are left alone, but ones removed from here are
      deleted.
    '';
  };

  config.assertions = lib.mapAttrsToList (name: client: {
    assertion = client.public == (client.secretFile == null);
    message =
      if client.public then
        "services.pocket-id.clients.${name} is public, so it can't have a secretFile."
      else
        "services.pocket-id.clients.${name} needs a secretFile, unless it's public.";
  }) config.services.pocket-id.clients;
}
