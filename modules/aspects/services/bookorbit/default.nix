{ aspectPath, lib, ... }:
let
  port = 3000;
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos =
      { config, ... }:
      {
        services.bookorbit = {
          enable = lib.mkDefault true;
          openFirewall = lib.mkDefault true;
          environment = {
            PORT = port;
            APP_URL = "http://${config.networking.hostName}.local:${toString port}";
          };
          environmentFile = config.age.secrets.bookorbit-env.path;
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
