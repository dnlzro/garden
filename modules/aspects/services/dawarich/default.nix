{
  aspectPath,
  den,
  garden,
  lib,
  ...
}:
let
  port = 3001;
  hostName = garden.domains.anonymous.dawarich;

  # Pocket ID's client for Dawarich (see pocket-id-clients below)
  client = {
    id = "dawarich";
    name = "Dawarich";
    pkce = true;
  };
  callbackURL = "https://${hostName}/users/auth/openid_connect/callback";
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos =
      { config, self', ... }:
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
          webPort = port;
        };

        # Only local services, like the reverse proxy, can reach it
        systemd.sockets.dawarich-web.listenStreams = lib.mkForce [
          "127.0.0.1:${toString cfg.webPort}"
        ];
      };

    pangolin-resources = {
      name = "Dawarich";
      domain = hostName;
      inherit port;
      # Private, except for shared location links
      pathAccess = lib.genAttrs [
        "/s/*"
        "/api/v1/shared/*"
        "/cable"
        "/assets/*"
        "/maplibre/*"
        "/maps_maplibre/*"
      ] (_: "public");
    };

    includes = [
      # Sign in with Pocket ID, if any host runs it
      #
      # NOTE: People who sign in this way get a Dawarich account on their first
      # visit, but not as admins. Make one an admin with:
      #
      #   sudo dawarich-rails runner "User.find_by!(email: '$email').update!(admin: true)"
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

            # The client secret
            age.secrets.dawarich-oidc-secret = {
              rekeyFile = ./oidc-secret.age;
              generator.script = "hex";
            };

            # The same secret, but for Dawarich to consume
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

        pocket-id-clients = client // {
          callbackURLs = [ callbackURL ];
          logoURL = "https://dawarich.app/img/logo.svg";
          darkLogoURL = "https://dawarich.app/img/press-kit/dawarich-logo-darkmode.svg";
          secretRekeyFile = ./oidc-secret.age;
        };
      })
    ];
  };
}
