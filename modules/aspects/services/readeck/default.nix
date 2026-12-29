{
  garden,
  lib,
  ...
}:
let
  hostName = garden.domains.anonymous.readeck;
in
{
  garden.optionalInputs.pleasance.leavesOut = [ "Readeck's Pangolin resource" ];

  den.aspects.services.readeck = {
    description = ''
      Runs Readeck, a read-later and bookmark manager, on `127.0.0.1` (default
      port 8000; change it with `services.readeck.port`). Pangolin serves it
      privately at `garden.domains.anonymous.readeck`.
    '';

    # The service has a dynamic user, so this is where its state really is
    persist = "/var/lib/private/readeck";

    settings.port = lib.mkOption {
      type = lib.types.port;
      default = 8000;
      description = ''
        Port Readeck listens on, on 127.0.0.1. Pangolin serves it from this
        port too.
      '';
    };

    nixos =
      { config, host, ... }:
      let
        inherit (host.settings.services.readeck) port;
        proxied = config.services.newt.enable || config.services.pangolin.enable;
      in
      {
        services.readeck = {
          enable = lib.mkDefault true;
          environmentFile = config.age.secrets.readeck-env.path;
          settings.server = {
            host = lib.mkDefault (if proxied then "127.0.0.1" else "0.0.0.0");
            inherit port;
            trusted_proxies = lib.mkDefault [ "127.0.0.1" ];
          }
          // lib.optionalAttrs (proxied && garden.optionalInputs.pleasance.available) {
            base_url = lib.mkDefault "https://${hostName}";
          };
        };

        # Keep Readeck's secret key across restarts; NixOS's module overwrites
        # config.toml on every start.
        age.secrets.readeck-env = {
          rekeyFile = ./env.age;
          generator.script =
            { pkgs, ... }:
            ''
              echo "READECK_SECRET_KEY=$(${lib.getExe pkgs.openssl} rand -hex 32)"
            '';
        };
      };

    includes = [
      (
        { host, ... }:
        {
          name = "services/readeck/${host.name}";
          # Den checks these values for every output, so leave them out
          # without Pleasance, whose domain they need (see
          # /docs/inputs-chicken-or-the-egg.md)
          pangolin-resources = lib.optionals garden.optionalInputs.pleasance.available [
            {
              name = "Readeck";
              domain = hostName;
              inherit (host.settings.services.readeck) port;
            }
          ];
        }
      )
    ];
  };
}
