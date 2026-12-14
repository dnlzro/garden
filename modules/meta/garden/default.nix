# Provide values and helpers (specific to this flake) to every module via the
# argument `garden`
{ config, lib, ... }:
let
  readOnly =
    type: description: default:
    lib.mkOption {
      inherit type description default;
      readOnly = true;
    };
in
{
  options.garden = {
    hosts = readOnly (lib.types.listOf lib.types.raw) "Every den host, as a flat list." (
      lib.concatMap lib.attrValues (lib.attrValues config.den.hosts)
    );

    users =
      readOnly (lib.types.listOf lib.types.raw)
        "Every den user (one entry per host they're on), as a flat list."
        (lib.concatMap (host: lib.attrValues host.users) config.garden.hosts);

    domains = lib.mkOption {
      type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
      default = { };
      example.personal = {
        "@" = "example.com";
        website = "www";
      };
      description = ''
        Domains by name. In each, "@" is the domain itself, and every other
        entry is a service's subdomain. Services read back as full names, so in
        the example, domains.personal.website is "www.example.com".

        domains.anonymous is set in Pleasance to keep it out of this repo.
      '';
      apply = lib.mapAttrs (
        name: domain:
        let
          apex = domain."@" or (throw "garden.domains.${name} needs \"@\", the domain itself");
        in
        lib.mapAttrs (service: label: if service == "@" then label else "${label}.${apex}") domain
      );
    };

    lib = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.raw;
      default = { };
      description = "Helper functions specific to this flake.";
    };
  };

  config._module.args.garden = config.garden;
}
