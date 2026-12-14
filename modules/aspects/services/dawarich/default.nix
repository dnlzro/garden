{
  aspectPath,
  den,
  lib,
  ...
}:
let
  # Pocket ID's client for Dawarich (see pocket-id-clients below)
  client = {
    id = "dawarich";
    name = "Dawarich";
    pkce = true;
  };
  callbackURL =
    config: "https://${config.services.dawarich.localDomain}/users/auth/openid_connect/callback";
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos =
      { config, self', ... }:
      let
        cfg = config.services.dawarich;
        caddy = config.services.caddy;
      in
      {
        services.dawarich = {
          enable = lib.mkDefault true;
          package = lib.mkDefault self'.packages.dawarich-unbranded;
          localDomain = lib.mkDefault "location.${caddy.domains.private}";
          # Caddy serves it instead, over a socket only Caddy can open
          configureNginx = false;
          unixSocket = "/run/dawarich/web.sock";
        };

        systemd.sockets.dawarich-web.socketConfig.SocketGroup = caddy.group;

        # Serve static files directly and pass everything else to Dawarich. See:
        # https://dawarich.app/docs/tutorials/reverse-proxy
        services.caddy.virtualHosts.${cfg.localDomain}.extraConfig = ''
          root * ${cfg.package}/public
          @static file
          handle @static {
            file_server
          }
          handle {
            reverse_proxy unix/${cfg.unixSocket}
          }
        '';
      };

    includes = [
      den.aspects.services.caddy

      # Sign in with Pocket ID, if the host runs it
      #
      # NOTE: People who sign in this way get a Dawarich account on their first
      # visit, but not as admins. Make one an admin with:
      #
      #   sudo dawarich-rails runner "User.find_by!(email: '$email').update!(admin: true)"
      (den.lib.policy.when ({ host, ... }: host.hasAspect den.aspects.services.pocket-id) {
        nixos =
          { config, ... }:
          let
            pocketId = config.services.pocket-id;
          in
          {
            services.dawarich = {
              environment = {
                OIDC_ISSUER = pocketId.settings.APP_URL;
                OIDC_CLIENT_ID = client.id;
                OIDC_PKCE_ENABLED = lib.boolToString client.pkce;
                OIDC_REDIRECT_URI = callbackURL config;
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

        pocket-id-clients =
          { config, ... }:
          client
          // {
            callbackURLs = [ (callbackURL config) ];
            secretFile = config.age.secrets.dawarich-oidc-secret.path;
          };
      })
    ];
  };
}
