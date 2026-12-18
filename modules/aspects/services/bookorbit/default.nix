{
  aspectPath,
  den,
  garden,
  lib,
  ...
}:
let
  port = 3000;
  libraryRoot = "/srv/books";
  hostName = garden.domains.anonymous.bookorbit;
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    description = ''
      Runs BookOrbit, a library and reader for ebooks, PDFs, audiobooks, and
      comics. Put your books in `${libraryRoot}` on its host. It's served at
      `https://${hostName}` through Pangolin, or on port ${toString port} of
      the host when neither Newt nor Pangolin runs there.

      On the first visit, BookOrbit asks for its setup token to create the
      admin account. The token is `SETUP_BOOTSTRAP_TOKEN` in
      `/run/agenix/bookorbit-env` on BookOrbit's host.

      When some host runs Pocket ID, BookOrbit can sign in through it, but
      BookOrbit can't take OIDC providers from Nix. Enter the issuer, client
      ID, and secret in its admin settings. The secret is in
      `/run/agenix/bookorbit-oidc-secret` on BookOrbit's host. Then link the
      admin account to Pocket ID and restart BookOrbit, which turns off
      password sign-in.
    '';

    nixos =
      { config, ... }:
      let
        proxied = config.services.newt.enable || config.services.pangolin.enable;
      in
      {
        services.bookorbit = {
          enable = lib.mkDefault true;
          openFirewall = lib.mkDefault (!proxied);
          environment = {
            PORT = port;
            HOST = lib.mkIf proxied "127.0.0.1";
            APP_URL =
              if proxied then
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
            # The same check as hasUsableOidcSuperuser in BookOrbit's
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
            # systemd reads this file again before each step, so ExecStart
            # sees what preStart wrote. The "-" lets preStart run before the
            # file exists.
            EnvironmentFile = [ "-/run/bookorbit/auth.env" ];
          };
        };

        systemd.tmpfiles.settings.bookorbit.${libraryRoot}.d = {
          inherit (config.services.bookorbit) user group;
          mode = "0700";
        };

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

    pangolin-resources = {
      name = "BookOrbit";
      domain = hostName;
      inherit port;
    };

    includes = [
      (den.lib.policy.when ({ host, ... }: garden.lib.pocket-id.enabled) {
        nixos.age.secrets.bookorbit-oidc-secret = {
          rekeyFile = ./oidc-secret.age;
          generator.script = "hex";
        };

        pocket-id-clients = {
          id = "bookorbit";
          name = "BookOrbit";
          callbackURLs = [
            "https://${hostName}/oauth2-callback"
            "bookorbit://oauth2-callback"
          ];
          logoURL = "https://raw.githubusercontent.com/bookorbit/bookorbit/refs/heads/main/docs/images/bookorbit-icon.png";
          secretRekeyFile = ./oidc-secret.age;
        };
      })
    ];
  };
}
