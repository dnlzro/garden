{
  den,
  garden,
  lib,
  ...
}:
let
  hostName = garden.domains.anonymous.dawarich;

  client = {
    id = "dawarich";
    name = "Dawarich";
    pkce = true;
  };
  callbackURL = "https://${hostName}/users/auth/openid_connect/callback";
in
{
  garden.optionalInputs.pleasance.leavesOut = [ "Dawarich's Pangolin resource and Pocket ID client" ];

  den.aspects.services.dawarich = {
    description = ''
      Runs Dawarich, a location-tracking app, on `127.0.0.1` (default port
      3001; change it with `services.dawarich.port`). Pangolin serves it at
      `garden.domains.anonymous.dawarich`, keeping it private except for shared
      location links.

      When some host runs Pocket ID, people sign in to Dawarich through it.
      They get a Dawarich account on their first visit, but not as admins. To
      make one an admin, run this on Dawarich's host:

        sudo dawarich-rails runner "User.find_by!(email: '<email>').update!(admin: true)"
    '';

    persist = [
      "/var/lib/dawarich"
      "/var/lib/postgresql"
      # Holds jobs that haven't run yet
      "/var/lib/redis-dawarich"
    ];

    settings.port = lib.mkOption {
      type = lib.types.port;
      default = 3001;
      description = ''
        Port Dawarich listens on, on 127.0.0.1. Pangolin serves it from this
        port too.
      '';
    };

    nixos =
      {
        config,
        host,
        self',
        ...
      }:
      let
        cfg = config.services.dawarich;
      in
      {
        services.dawarich = {
          enable = lib.mkDefault true;
          package = lib.mkDefault self'.packages.dawarich-unbranded;
          localDomain = hostName;
          # The host's reverse proxy serves it instead (see pangolin-resources
          # below). Dawarich serves its own static files.
          configureNginx = false;
          webPort = host.settings.services.dawarich.port;
        };

        # Only local services, like the reverse proxy, can reach it
        systemd.sockets.dawarich-web.listenStreams = lib.mkForce [
          "127.0.0.1:${toString cfg.webPort}"
        ];
      };

    includes = [
      (
        { host, ... }:
        {
          name = "services/dawarich/${host.name}";
          # Den checks these values for every output, so leave them out
          # without Pleasance, whose domain they need (see
          # /docs/inputs-chicken-or-the-egg.md)
          pangolin-resources = lib.optionals garden.optionalInputs.pleasance.available [
            {
              name = "Dawarich";
              domain = hostName;
              inherit (host.settings.services.dawarich) port;
              # Private, except for shared location links
              pathAccess = lib.genAttrs [
                "/s/*"
                "/api/v1/shared/*"
                "/cable"
                "/assets/*"
                "/maplibre/*"
                "/maps_maplibre/*"
              ] (_: "public");
            }
          ];
        }
      )
      (den.lib.policy.when ({ host, ... }: garden.lib.pocket-id.enabled) {
        nixos =
          { config, ... }:
          {
            services.dawarich = {
              environment = {
                OIDC_ISSUER = garden.lib.pocket-id.url;
                OIDC_CLIENT_ID = client.id;
                OIDC_PKCE_ENABLED = lib.boolToString client.pkce;
                OIDC_REDIRECT_URI = callbackURL;
                OIDC_PROVIDER_NAME = "Pocket ID";
                # Sign in only through Pocket ID. This also locks out the admin
                # account Dawarich creates with a well-known password.
                ALLOW_EMAIL_PASSWORD_LOGIN = lib.mkDefault "false";
              };
              extraEnvFiles = [ config.age.secrets.dawarich-oidc-env.path ];
            };

            age.secrets.dawarich-oidc-secret = {
              rekeyFile = ./oidc-secret.age;
              generator.script = "hex";
            };

            age.secrets.dawarich-oidc-env = {
              rekeyFile = ./oidc-env.age;
              owner = config.services.dawarich.user;
              generator = {
                dependencies.secret = config.age.secrets.dawarich-oidc-secret;
                script =
                  {
                    decrypt,
                    deps,
                    lib,
                    ...
                  }:
                  ''
                    secret=$(${decrypt} ${lib.escapeShellArg deps.secret.file}) || exit
                    echo "OIDC_CLIENT_SECRET=$secret"
                  '';
              };
            };
          };

        # Like its Pangolin resource
        pocket-id-clients = lib.optionals garden.optionalInputs.pleasance.available [
          (
            client
            // {
              callbackURLs = [ callbackURL ];
              logoURL = "https://dawarich.app/img/logo.svg";
              darkLogoURL = "https://dawarich.app/img/press-kit/dawarich-logo-darkmode.svg";
              secretRekeyFile = ./oidc-secret.age;
            }
          )
        ];
      })
    ];
  };
}
