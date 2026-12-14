{
  aspectPath,
  den,
  lib,
  ...
}:
let
  port = 3000;
  libraryRoot = "/srv/books";
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos =
      { config, ... }:
      let
        caddy = config.services.caddy;
        hostName = "books.${caddy.domains.private}";
      in
      {
        services.bookorbit = {
          enable = lib.mkDefault true;
          openFirewall = lib.mkDefault (!caddy.enable);
          environment = {
            PORT = port;
            HOST = lib.mkIf caddy.enable "127.0.0.1";
            APP_URL =
              if caddy.enable then
                "https://${hostName}"
              else
                "http://${config.networking.hostName}.local:${toString port}";
            LIBRARY_BROWSE_ROOT = libraryRoot;
          };
          environmentFile = config.age.secrets.bookorbit-env.path;
        };

        # Turn off password sign-in only after an admin can sign in through
        # OIDC; otherwise, BookOrbit won't start
        systemd.services.bookorbit = {
          path = [ config.services.postgresql.package ];
          preStart = ''
            # SOURCE: hasUsableOidcSuperuser in BookOrbit's
            # authentication-policy.service.ts
            ready=$(psql "$DATABASE_URL" -XtAq -v ON_ERROR_STOP=1 -c "
              select exists (
                select from users u
                join oidc_identities i on i.user_id = u.id
                join oidc_providers p on p.id = i.provider_id
                where u.active and u.is_superuser and p.enabled
              )
            ")
            if [[ $ready == t ]]; then
              echo DISABLE_LOCAL_AUTH=true
            else
              echo DISABLE_LOCAL_AUTH=false
            fi >"$RUNTIME_DIRECTORY/auth.env"
          '';
          serviceConfig = {
            RuntimeDirectory = "bookorbit";
            # systemd reads this before each step, preStart included; the
            # "-" lets preStart run before the file exists
            EnvironmentFile = [ "-/run/bookorbit/auth.env" ];
          };
        };

        systemd.tmpfiles.settings.bookorbit.${libraryRoot}.d = {
          inherit (config.services.bookorbit) user group;
          mode = "0700";
        };

        services.caddy.virtualHosts = lib.mkIf caddy.enable {
          ${hostName}.extraConfig = ''
            reverse_proxy 127.0.0.1:${toString port}
          '';
        };

        # NOTE: On first visit, BookOrbit asks for the setup token
        # (SETUP_BOOTSTRAP_TOKEN) to create the admin account
        age.secrets.bookorbit-env = {
          rekeyFile = ./env.age;
          generator.script =
            { pkgs, ... }:
            ''
              echo "JWT_SECRET=$(${lib.getExe pkgs.openssl} rand -hex 32)"
              echo "SETUP_BOOTSTRAP_TOKEN=$(${lib.getExe pkgs.openssl} rand -hex 32)"
              echo "BOOK_REQUEST_ENCRYPTION_KEY=$(${lib.getExe pkgs.openssl} rand -hex 32)"
            '';
        };
      };

    includes = [
      # Sign in with Pocket ID, if enabled
      #
      # NOTE: BookOrbit cannot configure OIDC providers declaratively; you must
      # enter the issuer, client ID, and secret in its admin settings. The
      # secret is in /run/agenix/bookorbit-oidc-secret on the host.
      #
      # Once configured, link the admin account to Pocket ID and restart
      # BookOrbit, which turns off password sign-in (see above).
      (den.lib.policy.when ({ host, ... }: host.hasAspect den.aspects.services.pocket-id) {
        nixos = {
          age.secrets.bookorbit-oidc-secret = {
            rekeyFile = ./oidc-secret.age;
            generator.script = "hex";
          };

          services.bookorbit.environment.OIDC_ALLOW_LOCAL_ISSUERS = "true";
        };

        pocket-id-clients =
          { config, ... }:
          {
            id = "bookorbit";
            name = "BookOrbit";
            callbackURLs = [ "${config.services.bookorbit.environment.APP_URL}/oauth2-callback" ];
            secretFile = config.age.secrets.bookorbit-oidc-secret.path;
          };
      })
    ];
  };
}
