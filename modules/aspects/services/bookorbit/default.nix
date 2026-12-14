{ aspectPath, lib, ... }:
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
            # Otherwise, BookOrbit refuses Pocket ID (whose address is on LAN)
            OIDC_ALLOW_LOCAL_ISSUERS = lib.mkIf config.services.pocket-id.enable "true";
            LIBRARY_BROWSE_ROOT = libraryRoot;
          };
          environmentFile = config.age.secrets.bookorbit-env.path;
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
            '';
        };
      };
  };
}
