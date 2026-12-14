{
  aspectPath,
  den,
  garden,
  inputs,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (den.lib.policy) pipe;

  # ID of the Pangolin organization that all sites and resources go in
  org = "default";
  # Pangolin's ID for garden.domains.anonymous. NixOS's Pangolin module lists
  # baseDomain in Pangolin's config under the name "domain1", and Pangolin uses
  # that name as the domain's ID.
  domain = "domain1";
  apex = garden.domains.anonymous."@";
in
{
  flake-file.inputs.declarative-runtime.url = "github:applicative-systems/declarative-runtime";

  # TODO: Improve (unslop) the quirk and option descriptions

  den.quirks.pangolin-sites = {
    description = ''
      Sites to create in Pangolin, from any host. Newt sends its host's site.
      Sites made in Pangolin itself are left alone, but ones removed from here
      are deleted.
    '';
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          description = "Site name, also its ID in Pangolin. Unique in the organization.";
        };
        newtId = mkOption {
          type = types.strMatching "[a-z0-9]{15}";
          description = "Newt's ID, which isn't secret: 15 lowercase letters and digits.";
        };
        secretRekeyFile = mkOption {
          type = types.path;
          description = ''
            Secret file (as in age.secrets.<name>.rekeyFile) with Newt's
            environment file, with NEWT_SECRET. Pangolin's host decrypts its own
            copy, and takes the secret out of it.
          '';
        };
      };
    };
  };

  den.quirks.pangolin-resources = {
    description = ''
      HTTP services on this host for Pangolin to serve, each at its own domain
      under garden.domains.anonymous. A public resource is open to the
      internet. A private one is open only to clients on Pangolin's mesh, but
      isn't supported yet.

      Pangolin (services.pangolin) serves its own host's directly. For a host
      that runs Newt (services.newt), Pangolin's host gathers them and serves
      them through Newt's tunnel.

        pangolin-resources = {
          name = "My App";
          domain = garden.domains.anonymous.my-app;
          port = 8080;
          public = true;
        };

      The service should listen only on 127.0.0.1.

      NOTE: Use plain values, not a function of config, on any host other than
      Pangolin's. Pangolin's host reads them while that host's config is still
      being evaluated, which is an infinite recursion.
    '';
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          description = "Name shown in Pangolin.";
        };
        domain = mkOption {
          type = types.str;
          description = "Domain to serve it at, from garden.domains.anonymous.";
        };
        port = mkOption {
          type = types.port;
          description = "Port it listens on, on 127.0.0.1.";
        };
        public = mkOption {
          type = types.bool;
          default = false;
          description = "Whether it's open to the internet, not just the mesh.";
        };
      };
    };
  };

  # Pangolin's host collects the pangolin-sites quirks from every host
  den.policies.pangolin-sites-from-fleet =
    { host, ... }:
    [
      (pipe.from "pangolin-sites" [
        (pipe.collectAll ({ host, ... }: true))
      ])
    ];

  # ...and the pangolin-resources quirks from every host, each wrapped as
  # { value; source; } so we know which host it came from (that's what
  # pipe.withProvenance does). This host's own come along too, but they don't
  # go into Pangolin; Traefik serves them directly (see below).
  #
  # NOTE: A quirk from another host can't depend on that host's config; that
  # causes infinite recursion. Also, pipe.withProvenance has to be the last
  # pipe: pipes after it don't understand the { value; source; } wrapping.
  den.policies.pangolin-resources-from-fleet =
    { host, ... }:
    [
      (pipe.from "pangolin-resources" [
        (pipe.collectAll ({ host, ... }: true))
        pipe.withProvenance
      ])
    ];

  den.aspects = lib.setAttrByPath aspectPath {
    includes = [
      den.policies.pangolin-sites-from-fleet
      den.policies.pangolin-resources-from-fleet
    ];

    nixos =
      {
        config,
        host,
        pangolin-sites,
        pangolin-resources,
        self',
        ...
      }:
      let
        sites = lib.listToAttrs (map (site: lib.nameValuePair site.name site) pangolin-sites);
        # Every service from every host, with `site` set to the host it's on
        all = map ({ value, source }: value // { site = source.host.name; }) pangolin-resources;
        remote = lib.filter (resource: resource.site != host.name) all;
        # Pangolin can only reach a service if its host has a site, meaning
        # it runs Newt
        hasSite = resource: sites ? ${resource.site};
        # Pangolin wants just the subdomain ("wiki"), not the whole domain
        # ("wiki.example.com")
        withSubdomain = service: service // { subdomain = lib.removeSuffix ".${apex}" service.domain; };
        resources = map withSubdomain (lib.filter hasSite remote);
        local = map withSubdomain (lib.filter (resource: resource.site == host.name) all);
        unreachable = lib.filter (resource: !hasSite resource) remote;
        duplicateDomains = lib.attrNames (
          lib.filterAttrs (_: services: lib.length services > 1) (
            lib.groupBy (service: service.domain) (resources ++ local)
          )
        );
      in
      {
        imports = [
          (import ./_runtime/module.nix {
            inherit (inputs) declarative-runtime;
            inherit (inputs.declarative-runtime.inputs) nix-tf-schema;
            provider = self'.packages.terraform-provider-pangolin;
          })
        ];

        services.pangolin = {
          enable = lib.mkDefault true;
          baseDomain = apex;
          dashboardDomain = garden.domains.anonymous.pangolin;
          # Opens ports 80 and 443 for Traefik, and 51820 and 21820 (UDP) for
          # the tunnels from sites
          openFirewall = lib.mkDefault true;
          # Let's Encrypt doesn't send emails anymore, so no address is needed
          letsEncryptEmail = lib.mkDefault "";
          environmentFile = config.age.secrets.pangolin-env.path;

          # Get one wildcard certificate (*.baseDomain) that covers every
          # subdomain, rather than one certificate per subdomain. Let's
          # Encrypt only gives out wildcards if we prove we own the domain by
          # adding a DNS record, which Traefik does through Porkbun's API.
          dnsProvider = "porkbun";
          settings.domains.${domain}.prefer_wildcard_cert = true;

          # This lets Pangolin copy Traefik's certificates and hand them to
          # sites, which only private resources need. It doesn't work here
          # anyway: Traefik keeps its certificates where only Traefik can
          # read them.
          settings.flags.enable_acme_cert_sync = false;

          # Hide paid-only features from the dashboard
          settings.flags.disable_enterprise_features = true;

          # The runtime below needs Pangolin's integration API, the part of
          # Pangolin meant for scripts
          settings.flags.enable_integration_api = true;

          settings.app = {
            # Don't announce new releases; Nix decides which version we run
            notifications.new_releases = false;
            # Don't show Pangolin's news about features and announcements
            notifications.product_updates = false;
            # Don't send anonymous usage stats to Pangolin's developers
            telemetry.anonymous_usage = false;
          };

          runtime = {
            enable = true;
            tokenFile = config.age.secrets.pangolin-env.path;
            grantTokenActions = true;
            adminCredentialsFile = config.age.secrets.pangolin-admin.path;
            org = {
              org_id = org;
              name = "Default";
              # What the dashboard picks for the first org: the first /24 of
              # each of Pangolin's default subnet groups (orgs.subnet_group
              # and orgs.utility_subnet_group in Pangolin's config)
              subnet = "100.90.128.0/24";
              utility_subnet = "100.96.128.0/24";
            };

            site = lib.mapAttrs (name: site: {
              nice_id = name;
              newt_id = site.newtId;
              # The host's whole Newt environment file. The runtime picks the
              # NEWT_SECRET line out of it.
              newt_secretFile = config.age.secrets."pangolin-site-${name}".path;
            }) sites;

            resource =
              lib.throwIf (duplicateDomains != [ ])
                "More than one public service wants these domains: ${lib.concatStringsSep ", " duplicateDomains}"
                (
                  lib.listToAttrs (
                    map (
                      resource:
                      lib.nameValuePair resource.subdomain {
                        inherit (resource) name subdomain;
                        domain_id = domain;
                        # Turn off Pangolin's login page in front of the
                        # service. Each service has its own login, and a second
                        # one would get in the way of their apps.
                        sso = false;
                      }
                    ) resources
                  )
                );

            target = lib.listToAttrs (
              map (
                resource:
                lib.nameValuePair resource.subdomain {
                  resource_id = resource.subdomain;
                  site_id = resource.site;
                  method = "http";
                  ip = "127.0.0.1";
                  inherit (resource) port;
                }
              ) resources
            );
          };
        };

        # Secrets for Traefik, from pangolin-traefik-env (below): the Porkbun
        # API keys it needs for the wildcard certificate (PORKBUN_API_KEY and
        # PORKBUN_SECRET_API_KEY)
        services.traefik.environmentFiles = [ config.age.secrets.pangolin-traefik-env.path ];

        services.traefik.dynamicConfigOptions.http = lib.mkMerge (
          [
            {
              # Fix how the wildcard certificate is requested. NixOS's Pangolin
              # module lists the base domain and the wildcard as two separate
              # certificates, and the wildcard one has no main domain, which
              # Traefik rejects. Instead, ask for one certificate for the base
              # domain that also covers the wildcard.
              routers.next-router.tls.domains = lib.mkForce [
                {
                  main = apex;
                  sans = [ "*.${apex}" ];
                }
              ];

              # Traefik also makes Pangolin's integration API public, at
              # api.<baseDomain>. Anyone with an API key could do anything
              # there. The runtime doesn't go through Traefik (it talks to
              # Pangolin directly), so block everyone except this host itself.
              middlewares.local-only.ipAllowList.sourceRange = [
                "127.0.0.1/32"
                "::1/128"
              ];
              routers.int-api-router.middlewares = [ "local-only" ];
            }
          ]
          # Serve this host's own services straight through Traefik, since
          # they don't need a tunnel. The wildcard certificate covers them.
          ++ map (service: {
            routers."local-${service.subdomain}" = {
              rule = "Host(`${service.domain}`)";
              service = "local-${service.subdomain}";
              entryPoints = [ "websecure" ];
              tls.certResolver = "letsencrypt";
            };
            services."local-${service.subdomain}".loadBalancer.servers = [
              { url = "http://127.0.0.1:${toString service.port}"; }
            ];
          }) local
        );

        # NixOS's Pangolin module gives Gerbil (Pangolin's tunnel server)
        # pangolin-env too. Gerbil doesn't need anything in it, and the file
        # holds the root API key, so take it away.
        systemd.services.gerbil.serviceConfig.EnvironmentFile = lib.mkForce [ ];

        # Fail the build if this host would serve any domain other than the
        # anonymous one (see the top of this file)
        assertions =
          let
            isAnonymous = name: name == apex || lib.hasSuffix ".${apex}" name;
            routers = lib.attrValues config.services.traefik.dynamicConfigOptions.http.routers or { };
            # Every domain named in a Traefik router's rule, as Host(`...`)
            ruleHosts = lib.concatMap (
              router:
              lib.concatLists (lib.filter lib.isList (builtins.split "Host\\(`([^`]*)`\\)" router.rule or ""))
            ) routers;
            certHosts = lib.concatMap (
              router:
              lib.concatMap (domain: lib.toList domain.main or [ ] ++ lib.toList domain.sans or [ ]) (
                lib.attrByPath [ "tls" "domains" ] [ ] router
              )
            ) routers;
            # NixOS's Pangolin module fills in domain1's base_domain from
            # baseDomain, so it isn't in settings.domains itself
            pangolinDomains = lib.mapAttrsToList (
              id: settings:
              if id == domain then config.services.pangolin.baseDomain else settings.base_domain or id
            ) config.services.pangolin.settings.domains;
            # A service must be on a subdomain, not on the anonymous domain
            # itself
            services = lib.filter (name: !lib.hasSuffix ".${apex}" name) (
              map (service: service.domain) (resources ++ local)
            );
            others =
              lib.filter (name: !isAnonymous name) (ruleHosts ++ certHosts ++ pangolinDomains) ++ services;
            private = lib.filter (service: !service.public) (resources ++ local);
          in
          [
            {
              assertion = others == [ ];
              message = "Pangolin's host should serve only garden.domains.anonymous, but also serves: ${lib.concatStringsSep ", " (lib.unique others)}";
            }
            {
              assertion = private == [ ];
              message = "Private resources aren't supported yet: ${
                lib.concatMapStringsSep ", " (service: service.name) private
              }. Set public = true to open them to the internet.";
            }
          ];

        warnings = map (
          service: "${service.name} (${service.domain}) won't be public: ${service.site} doesn't run Newt."
        ) unreachable;

        age.secrets = lib.mkMerge [
          {
            pangolin-traefik-env.rekeyFile = ./traefik-env.age;
            pangolin-env = {
              rekeyFile = ./env.age;
              # PANGOLIN_ROOT_API_KEY is used twice. Pangolin reads it and adds
              # the key to its database on startup. The runtime above reads it
              # too, gives the key permission to do everything, and signs in
              # with it. The key looks like <ID>.<secret>. The ID (15 lowercase
              # letters and digits) never changes, so when the secret is
              # regenerated, Pangolin replaces the old key rather than keeping
              # both.
              generator.script =
                { pkgs, ... }:
                ''
                  echo "SERVER_SECRET=$(${lib.getExe pkgs.openssl} rand -hex 32)"
                  echo "PANGOLIN_ROOT_API_KEY=nixosrootapikey.$(${lib.getExe pkgs.openssl} rand -hex 32)"
                '';
            };
          }

          {
            # The admin account's email and password (see
            # adminCredentialsFile). The email doesn't have to receive mail.
            # Pangolin wants the password to have an uppercase and a
            # lowercase letter, a digit and a special character, which the
            # "-Aa1" on the end makes sure of.
            pangolin-admin = {
              rekeyFile = ./admin.age;
              generator.script =
                { pkgs, ... }:
                ''
                  echo "PANGOLIN_ADMIN_EMAIL=admin@${apex}"
                  echo "PANGOLIN_ADMIN_PASSWORD=$(${lib.getExe pkgs.openssl} rand -hex 24)-Aa1"
                '';
            };
          }

          # Each site's Newt environment file, so the runtime above can read
          # its NEWT_SECRET
          (lib.mapAttrs' (
            name: site: lib.nameValuePair "pangolin-site-${name}" { rekeyFile = site.secretRekeyFile; }
          ) sites)
        ];
      };
  };
}
