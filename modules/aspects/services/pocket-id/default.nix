{
  aspectPath,
  den,
  inputs,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;

  # What a service gives Pocket ID through the pocket-id-clients quirk
  clientModule =
    { config, ... }:
    {
      options = {
        id = mkOption {
          type = types.str;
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
          apply =
            secretFile:
            if config.public && secretFile != null then
              throw "Pocket ID client ${config.id} is public, so it can't have a secretFile."
            else if !config.public && secretFile == null then
              throw "Pocket ID client ${config.id} needs a secretFile, unless it's public."
            else
              secretFile;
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
  flake-file.inputs.declarative-runtime.url = "github:applicative-systems/declarative-runtime";

  den.quirks.pocket-id-clients = {
    description = ''
      OIDC clients to add to Pocket ID on the same host. A service adds its own,
      along with anything else it needs for Pocket ID, only on hosts that run it:

        includes = [
          (den.lib.policy.when ({ host, ... }: host.hasAspect den.aspects.services.pocket-id) {
            nixos.age.secrets.my-app-oidc-secret = { ... };

            pocket-id-clients = { config, ... }: {
              id = "my-app";
              name = "My App";
              callbackURLs = [ "https://my-app.example.com/callback" ];
              secretFile = config.age.secrets.my-app-oidc-secret.path;
            };
          })
        ];

      See clientModule in ./default.nix for every field. Clients made in Pocket
      ID itself are left alone, but ones removed from here are deleted.
    '';
    type = types.submodule clientModule;
  };

  den.aspects = lib.setAttrByPath aspectPath {
    # Passkeys only work over HTTPS, which Caddy provides
    includes = [ den.aspects.services.caddy ];

    nixos =
      {
        config,
        pkgs,
        pocket-id-clients,
        self',
        ...
      }:
      let
        cfg = config.services.pocket-id;
        hostName = "auth.${config.services.caddy.domains.private}";

        duplicateIds = lib.attrNames (
          lib.filterAttrs (_: clients: lib.length clients > 1) (lib.groupBy (c: c.id) pocket-id-clients)
        );
      in
      {
        imports = [
          (import ./_runtime/module.nix {
            inherit (inputs) declarative-runtime;
            inherit (inputs.declarative-runtime.inputs) nix-tf-schema;
            provider = self'.packages.terraform-provider-pocketid;
          })
        ];

        services.pocket-id = {
          enable = lib.mkDefault true;
          package = lib.mkDefault self'.packages.pocket-id-bin;
          settings = {
            APP_URL = "https://${hostName}";
            # Only local services, like Caddy, can reach it
            HOST = "127.0.0.1";
            PORT = 1411;
            TRUST_PROXY = true;
            ANALYTICS_DISABLED = true;
            VERSION_CHECK_DISABLED = true;

            REQUIRE_USER_EMAIL = false;
            APPEARANCE = builtins.toJSON {
              layout = "sidebar";
              signInLayout = "card";
              textSize = 15;
              radius = 0.5;
            };
          };
          credentials = {
            ENCRYPTION_KEY = config.age.secrets.pocket-id-encryption-key.path;
            STATIC_API_KEY = config.age.secrets.pocket-id-static-api-key.path;
          };

          runtime = {
            inherit (cfg) enable;
            baseUrl = "http://${cfg.settings.HOST}:${toString cfg.settings.PORT}";
            client =
              lib.throwIf (duplicateIds != [ ])
                "Pocket ID client IDs must be unique, but more than one service sent: ${lib.concatStringsSep ", " duplicateIds}"
                (
                  lib.listToAttrs (
                    map (
                      client:
                      lib.nameValuePair client.id {
                        client_id = client.id;
                        inherit (client) name;
                        callback_urls = client.callbackURLs;
                        is_public = client.public;
                        pkce_enabled = client.pkce;
                        client_secretFile = if client.secretFile == null then null else toString client.secretFile;
                      }
                    ) pocket-id-clients
                  )
                );
          };
        };

        services.caddy.virtualHosts.${hostName}.extraConfig = ''
          reverse_proxy ${cfg.settings.HOST}:${toString cfg.settings.PORT}
        '';

        age.secrets = {
          pocket-id-encryption-key = {
            rekeyFile = ./encryption-key.age;
            owner = cfg.user;
            generator.script = "base64";
          };
          pocket-id-static-api-key = {
            rekeyFile = ./static-api-key.age;
            generator.script = "hex";
          };
        };

        # Pocket ID's own recovery command, with the settings it needs. See:
        # https://pocket-id.org/docs/troubleshooting/account-recovery
        environment.systemPackages = [
          (pkgs.writeShellApplication {
            name = "pocket-id-login-link";
            runtimeInputs = [ pkgs.util-linux ];
            text = ''
              if [[ $# -ne 1 ]]; then
                echo "usage: pocket-id-login-link <username or email>" >&2
                exit 64
              fi
              ENCRYPTION_KEY=$(<${cfg.credentials.ENCRYPTION_KEY})
              export ENCRYPTION_KEY
              cd ${cfg.dataDir}
              exec runuser -u ${cfg.user} -- env \
                APP_URL=${cfg.settings.APP_URL} \
                ${lib.getExe cfg.package} one-time-access-token "$1"
            '';
          })
        ];
      };
  };
}
