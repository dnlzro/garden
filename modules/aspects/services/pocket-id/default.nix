{
  aspectPath,
  lib,
  ...
}:
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos =
      {
        config,
        pkgs,
        self',
        ...
      }:
      let
        cfg = config.services.pocket-id;
        hostName = "auth.${config.services.caddy.domains.private}";
      in
      {
        assertions = [
          {
            assertion = config.services.caddy.enable;
            message = "services.pocket-id needs services.caddy, since passkeys only work over HTTPS.";
          }
        ];

        services.pocket-id = {
          enable = lib.mkDefault true;
          package = lib.mkDefault self'.packages.pocket-id-bin;
          settings = {
            APP_URL = "https://${hostName}";
            # Only Caddy can reach it
            HOST = "127.0.0.1";
            PORT = 1411;
            TRUST_PROXY = true;
            ANALYTICS_DISABLED = true;
            VERSION_CHECK_DISABLED = true;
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
