{
  den,
  garden,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (den.lib.policy) pipe;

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
        logoURL = mkOption {
          type = types.nullOr types.str;
          default = null;
          example = "https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/svg/immich.svg";
          description = ''
            Icon shown to users, downloaded by Pocket ID. Removing it deletes
            the icon; leaving it unset keeps one added by hand.
          '';
        };
        darkLogoURL = mkOption {
          type = types.nullOr types.str;
          default = null;
          description = "Like `logoURL`, but for dark mode.";
        };
        public = mkOption {
          type = types.bool;
          default = false;
          description = "Whether the client has no secret, like an app on a phone.";
        };
        secretRekeyFile = mkOption {
          type = types.nullOr types.path;
          default = null;
          description = ''
            Secret file (as in `age.secrets.<name>.rekeyFile`) with the client
            secret: at least 16 printable ASCII characters. Every client needs
            one, unless it's public. Pocket ID's host decrypts its own copy, so
            the service can run on another host.
          '';
          apply =
            secretRekeyFile:
            if config.public && secretRekeyFile != null then
              throw "Pocket ID client ${config.id} is public, so it can't have a secretRekeyFile."
            else if !config.public && secretRekeyFile == null then
              throw "Pocket ID client ${config.id} needs a secretRekeyFile, unless it's public."
            else
              secretRekeyFile;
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
  # Same as in ../pangolin
  flake-file.inputs.declarative-runtime.url = "github:dnlzro/declarative-runtime/dogfood";

  garden.optionalInputs.pleasance.leavesOut = [ "Pocket ID's Pangolin resource" ];

  garden.lib.pocket-id = {
    url = "https://${garden.domains.anonymous.pocket-id}";
    enabled = lib.any (host: host.hasAspect den.aspects.services.pocket-id) garden.hosts;
  };

  den.attributes.pocket-id-clients = {
    description = ''
      OIDC clients to add to Pocket ID, from any host. A service adds its own,
      along with anything else it needs for Pocket ID, only if some host runs
      it:

        includes = [
          (den.lib.policy.when (_: garden.lib.pocket-id.enabled) {
            nixos.age.secrets.my-app-oidc-secret.rekeyFile = ./oidc-secret.age;

            pocket-id-clients = {
              id = "my-app";
              name = "My App";
              callbackURLs = [ "https://my-app.example.com/callback" ];
              secretRekeyFile = ./oidc-secret.age;
            };
          })
        ];

      Clients made in Pocket ID itself are left alone, but ones removed from
      here are deleted.
    '';
    type = types.submodule clientModule;
  };

  # Pocket ID's host gathers clients from every host, not just its own
  den.policies.pocket-id-clients-from-fleet =
    { host, ... }:
    [
      (pipe.from "pocket-id-clients" [
        (pipe.collectAll ({ host, ... }: true))
      ])
    ];

  den.aspects.services.pocket-id = {
    description = ''
      Runs Pocket ID, which signs you in to other services with a passkey.
      Services on any host add themselves as clients through
      `pocket-id-clients`.

      Until the admin account exists, whoever opens Pocket ID first gets to
      create it. Open `${garden.lib.pocket-id.url}` and create it as soon as
      the host is first deployed.

      If you lose your passkeys, run `sudo pocket-id-login-link <username or
      email>` on Pocket ID's host for a one-time sign-in link.
    '';

    settings.port = mkOption {
      type = types.port;
      default = 1411;
      description = ''
        Port Pocket ID listens on, on 127.0.0.1. Pangolin serves it from this
        port too.
      '';
    };

    includes = [
      den.policies.pocket-id-clients-from-fleet

      (
        { host, ... }:
        {
          name = "services/pocket-id/${host.name}";
          # Passkeys only work over HTTPS, which the host's reverse proxy
          # provides
          #
          # Den checks these values for every output, so leave them out
          # without Pleasance, whose domain they need (see
          # /docs/inputs-chicken-or-the-egg.md)
          pangolin-resources = lib.optionals garden.optionalInputs.pleasance.available [
            {
              name = "Pocket ID";
              domain = garden.domains.anonymous.pocket-id;
              inherit (host.settings.services.pocket-id) port;
              # Services and Pangolin's clients sign in through it from anywhere
              access = "public";
            }
          ];
        }
      )
    ];

    nixos =
      {
        config,
        host,
        options,
        pkgs,
        pocket-id-clients,
        self',
        ...
      }:
      let
        cfg = config.services.pocket-id;
        duplicateIds = lib.attrNames (
          lib.filterAttrs (_: clients: lib.length clients > 1) (lib.groupBy (c: c.id) pocket-id-clients)
        );
      in
      {
        imports = [
          (garden.lib.requireInput "declarative-runtime" "services.pocket-id").nixosModules.pocket-id
        ];

        assertions = [
          {
            # Whether nixpkgs' Pocket ID module takes attribute sets as settings
            assertion =
              !(options.services.pocket-id.settings.type.nestedTypes.freeformType.nestedTypes.elemType.check { });
            message = ''
              nixpkgs now includes https://github.com/NixOS/nixpkgs/pull/604780:
              drop builtins.toJSON from services.pocket-id.settings.APPEARANCE.
              Then remove this assertion.
            '';
          }
        ];

        age.secrets = lib.mkMerge [
          (lib.listToAttrs (
            map (
              client: lib.nameValuePair "pocket-id-client-${client.id}" { rekeyFile = client.secretRekeyFile; }
            ) (lib.filter (client: client.secretRekeyFile != null) pocket-id-clients)
          ))
          {
            pocket-id-encryption-key = {
              rekeyFile = ./encryption-key.age;
              owner = cfg.user;
              generator.script = "base64";
            };
            pocket-id-static-api-key = {
              rekeyFile = ./static-api-key.age;
              generator.script = "hex";
            };
          }
        ];

        services.pocket-id = {
          enable = lib.mkDefault true;
          package = lib.mkDefault self'.packages.pocket-id-bin;
          settings = {
            APP_URL = garden.lib.pocket-id.url;
            # Only local services, like the reverse proxy, can reach it
            HOST = "127.0.0.1";
            PORT = host.settings.services.pocket-id.port;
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
                        logo_url = client.logoURL;
                        dark_logo_url = client.darkLogoURL;
                        client_secretFile =
                          if client.public then null else config.age.secrets."pocket-id-client-${client.id}".path;
                      }
                    ) pocket-id-clients
                  )
                );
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
