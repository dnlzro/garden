{
  aspectPath,
  den,
  lib,
  ...
}:
{
  den.quirks.pocket-id-clients.description = ''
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

    See ./_clients.nix for every field.
  '';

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
      in
      {
        imports = [
          ./_clients.nix
          ./_clients-sync.nix
        ];

        services.pocket-id.clients = lib.mkMerge (
          map (client: { ${client.id} = client; }) pocket-id-clients
        );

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
          credentials.ENCRYPTION_KEY = config.age.secrets.pocket-id-encryption-key.path;
        };

        services.caddy.virtualHosts.${hostName}.extraConfig = ''
          reverse_proxy ${cfg.settings.HOST}:${toString cfg.settings.PORT}
        '';

        # Protects Pocket ID's signing keys and stored secrets
        age.secrets.pocket-id-encryption-key = {
          rekeyFile = ./encryption-key.age;
          # Readable by pocket-id-login-link (below), which runs as the service
          # user
          owner = cfg.user;
          generator.script = "base64";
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
