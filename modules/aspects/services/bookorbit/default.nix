{
  den,
  garden,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;

  hostName = garden.domains.anonymous.bookorbit;

  settings = {
    port = mkOption {
      type = types.port;
      default = 3000;
      description = ''
        Port BookOrbit listens on. Pangolin serves it from this port too.
      '';
    };
    libraryDirectory = mkOption {
      type = types.strMatching "/.*";
      default = "/srv/books";
      description = "Absolute path of the folder BookOrbit reads your books from.";
    };
  };
in
{
  garden.optionalInputs.pleasance.leavesOut = [
    "BookOrbit's Pangolin resource and Pocket ID client"
  ];

  den.aspects.services.bookorbit = {
    description = ''
      Runs BookOrbit, a library and reader for ebooks, PDFs, audiobooks, and
      comics. Put your books in `${settings.libraryDirectory.default}` on its
      host. It's served at `garden.domains.anonymous.bookorbit` through
      Pangolin, or on port ${toString settings.port.default} of the host when
      neither Newt nor Pangolin runs there. The host's
      `services.bookorbit.libraryDirectory` and `services.bookorbit.port`
      settings change the folder and the port.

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

    inherit settings;

    persist = [
      "/var/lib/bookorbit"
      "/var/lib/postgresql"
    ];

    nixos =
      { config, host, ... }:
      let
        inherit (host.settings.services.bookorbit) port libraryDirectory;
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
            LIBRARY_BROWSE_ROOT = libraryDirectory;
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

        systemd.tmpfiles.settings.bookorbit.${libraryDirectory}.d = {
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

    includes = [
      (
        { host, ... }:
        {
          name = "services/bookorbit/${host.name}";

          persist = host.settings.services.bookorbit.libraryDirectory;

          # Den checks these values for every output, so leave them out
          # without Pleasance, whose domain they need (see
          # /docs/inputs-chicken-or-the-egg.md)
          pangolin-resources = lib.optionals garden.optionalInputs.pleasance.available [
            {
              name = "BookOrbit";
              domain = hostName;
              inherit (host.settings.services.bookorbit) port;
            }
          ];
        }
      )
      (den.lib.policy.when ({ host, ... }: garden.lib.pocket-id.enabled) {
        nixos.age.secrets.bookorbit-oidc-secret = {
          rekeyFile = ./oidc-secret.age;
          generator.script = "hex";
        };

        # Like its Pangolin resource
        pocket-id-clients = lib.optionals garden.optionalInputs.pleasance.available [
          {
            id = "bookorbit";
            name = "BookOrbit";
            callbackURLs = [
              "https://${hostName}/oauth2-callback"
              "bookorbit://oauth2-callback"
            ];
            logoURL = "https://raw.githubusercontent.com/bookorbit/bookorbit/refs/heads/main/docs/images/bookorbit-icon.png";
            secretRekeyFile = ./oidc-secret.age;
          }
        ];
      })
    ];
  };
}
