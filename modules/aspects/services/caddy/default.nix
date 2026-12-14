{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos =
      { config, self', ... }:
      let
        wildcards = map (domain: "*.${domain}") (lib.attrValues config.services.caddy.domains);
      in
      {
        options.services.caddy.domains = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          example = {
            private = "example.com";
          };
          description = "Domains to get a wildcard certificate for, by name.";
        };

        config = {
          services.caddy = {
            enable = lib.mkDefault true;
            package = lib.mkDefault self'.packages.caddy-porkbun;
            openFirewall = lib.mkDefault true;
            environmentFile = config.age.secrets.caddy-env.path;
            globalConfig = ''
              acme_dns porkbun {
                api_key {env.PORKBUN_API_KEY}
                api_secret_key {env.PORKBUN_API_SECRET_KEY}
              }
            ''
            + lib.optionalString (wildcards != [ ]) ''
              tls_automate_names ${lib.concatStringsSep " " wildcards}
            '';
          };

          # Contains Porkbun API keys
          age.secrets.caddy-env.rekeyFile = ./env.age;
        };
      };
  };
}
