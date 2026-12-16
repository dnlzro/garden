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
          description = "Site name, also its ID in Pangolin.";
        };
        newtId = mkOption {
          type = types.strMatching "[a-z0-9]{15}";
          description = "Newt's ID, which isn't secret: 15 lowercase letters and digits, like the ones Pangolin makes.";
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

  den.quirks.pangolin-clients = {
    description = ''
      Machine clients to create in Pangolin, from any host: devices running
      Pangolin's CLI with their own ID and secret, rather than someone's
      account. Each one can reach every private service. The pangolin-cli
      aspect sends its host's client. Clients removed from here are deleted.
    '';
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          description = "Client name, as shown in Pangolin.";
        };
        olmId = mkOption {
          type = types.strMatching "[a-z0-9]{15}";
          description = "The client's ID, which isn't secret: 15 lowercase letters and digits, like the ones Pangolin makes.";
        };
        secretRekeyFile = mkOption {
          type = types.path;
          description = ''
            Secret file (as in age.secrets.<name>.rekeyFile) with the CLI's
            environment file, with PANGOLIN_CLIENT_SECRET. Pangolin's host
            decrypts its own copy, and takes the secret out of it.
          '';
        };
      };
    };
  };

  den.quirks.pangolin-resources = {
    description = ''
      HTTP services on this host for Pangolin to serve, each at its own domain
      under garden.domains.anonymous.

      Pangolin (services.pangolin) serves its own host's directly, which can
      only be public. For a host that runs Newt (services.newt), Pangolin's
      host gathers them and serves them through Newt's tunnel.

        pangolin-resources = {
          name = "My App";
          domain = garden.domains.anonymous.my-app;
          port = 8080;
          # Private, but anyone can open links under /share
          pathAccess."/share/*" = "public";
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
        # TODO: Add "protected": public, but behind Pangolin's sign-in page,
        # with Pocket ID as Pangolin's identity provider. pathAccess could
        # then make paths of a protected service public, or paths of a public
        # service protected (Pangolin's PASS rule).
        access = mkOption {
          type = types.enum [
            "private"
            "public"
          ];
          default = "private";
          description = ''
            Who can reach it:

            - private: only devices running one of Pangolin's clients,
              either signed in to a Pangolin account with access to it, or
              as a machine client (see pangolin-clients). The org's admins
              and every machine client have access to every private service.
              On those devices, the domain goes through the tunnel to the
              service, over HTTPS.
            - public: anyone on the internet.
          '';
        };
        pathAccess = mkOption {
          type = types.attrsOf (types.enum [ "public" ]);
          default = { };
          example = {
            "/share/*" = "public";
            "/assets/*" = "public";
          };
          description = ''
            Access for some paths that differs from `access`. For now, only
            a private service's paths can be made public: anyone on the
            internet can reach them, at the same domain, and Pangolin refuses
            everything else.

            A path can't be made private, since private access is a route
            through the tunnel to the whole service, not a rule about paths.

            In a path, "*" stands for any number of segments ("/share/*"
            matches /share, /share/a and /share/a/b), or for part of one
            ("/*.png"). The query string isn't matched.
          '';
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

  den.policies.pangolin-clients-from-fleet =
    { host, ... }:
    [
      (pipe.from "pangolin-clients" [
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
      den.policies.pangolin-clients-from-fleet
      den.policies.pangolin-resources-from-fleet
    ];

    nixos =
      {
        config,
        host,
        pangolin-sites,
        pangolin-clients,
        pangolin-resources,
        pkgs,
        self',
        ...
      }:
      let
        inherit (config.services.pangolin) dataDir;
        # Where Traefik keeps its certificates (set by NixOS's Pangolin
        # module), and Pangolin's copy (see pangolin-acme-sync below)
        traefikAcme = "${dataDir}/config/letsencrypt/acme.json";
        acmeCopy = "${dataDir}/config/acme-sync/acme.json";
        byName =
          quirkKey: items:
          let
            duplicates = lib.attrNames (
              lib.filterAttrs (_: named: lib.length named > 1) (lib.groupBy (item: item.name) items)
            );
          in
          lib.throwIf (duplicates != [ ])
            "More than one ${quirkKey} quirk has these names: ${lib.concatStringsSep ", " duplicates}"
            (lib.listToAttrs (map (item: lib.nameValuePair item.name item) items));
        sites = byName "pangolin-sites" pangolin-sites;
        clients = byName "pangolin-clients" pangolin-clients;
        # Every service from every host, with `site` set to the host it's on
        all = map ({ value, source }: value // { site = source.host.name; }) pangolin-resources;
        remote = lib.filter (resource: resource.site != host.name) all;
        # Pangolin can only reach a service if its host has a site, meaning
        # it runs Newt
        hasSite = resource: sites ? ${resource.site};
        # Pangolin wants just the subdomain ("wiki"), not the whole domain
        # ("wiki.example.com")
        withSubdomain =
          service:
          service
          // {
            subdomain = lib.removeSuffix ".${apex}" service.domain;
            publicPaths = lib.attrNames (lib.filterAttrs (_: access: access == "public") service.pathAccess);
          };
        reachable = map withSubdomain (lib.filter hasSite remote);
        local = map withSubdomain (lib.filter (resource: resource.site == host.name) all);
        private = lib.filter (resource: resource.access == "private") reachable;
        public = lib.filter (
          resource: resource.access == "public" || resource.publicPaths != [ ]
        ) reachable;
        unreachable = lib.filter (resource: !hasSite resource) remote;
        duplicateDomains = lib.attrNames (
          lib.filterAttrs (_: services: lib.length services > 1) (
            lib.groupBy (service: service.domain) (reachable ++ local)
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

          # Private services need a certificate on their site, which serves
          # them over HTTPS. Pangolin reads Traefik's wildcard certificate and
          # sends it to sites; this is where to read it from. Traefik keeps
          # its own copy where only Traefik can read it, so
          # pangolin-acme-sync (below) makes one for Pangolin.
          settings.flags.enable_acme_cert_sync = true;
          settings.acme.acme_json_path = acmeCopy;
          settings.flags.disable_private_http_placeholder = true;
          # Have the placeholder routes use the wildcard certificate, not one
          # of their own: a certificate of their own would put their domains
          # in public certificate logs
          settings.traefik.prefer_wildcard_cert = true;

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
              # Pangolin's dashboard chooses these defaults for the first org
              subnet = "100.90.128.0/20";
              utility_subnet = "100.96.128.0/20";
            };

            site = lib.mapAttrs (name: site: {
              nice_id = name;
              newt_id = site.newtId;
              # The host's whole Newt environment file. The runtime picks the
              # NEWT_SECRET line out of it.
              newt_secretFile = config.age.secrets."pangolin-site-${name}".path;
            }) sites;

            client = lib.mapAttrs (name: client: {
              inherit name;
              olm_id = client.olmId;
              # The CLI's whole environment file. The runtime picks the
              # PANGOLIN_CLIENT_SECRET line out of it.
              secretFile = config.age.secrets."pangolin-client-${name}".path;
            }) clients;

            # Every client can reach every private service
            site_resource_client = lib.listToAttrs (
              lib.concatMap (
                client:
                map (
                  resource:
                  lib.nameValuePair "${client}-${resource.subdomain}" {
                    site_resource_id = resource.subdomain;
                    client_id = client;
                  }
                ) private
              ) (lib.attrNames clients)
            );

            resource =
              lib.throwIf (duplicateDomains != [ ])
                "More than one public service wants these domains: ${lib.concatStringsSep ", " duplicateDomains}"
                (
                  lib.listToAttrs (
                    map (
                      resource:
                      lib.nameValuePair resource.subdomain (
                        {
                          inherit (resource) name subdomain;
                          domain_id = domain;
                          # Turn off Pangolin's login page in front of the
                          # service. Each service has its own login, and a
                          # second one would get in the way of their apps.
                          sso = false;
                        }
                        // lib.optionalAttrs (resource.access == "private") {
                          # Check the rules below, which let through just the
                          # public paths
                          apply_rules = true;
                        }
                      )
                    ) public
                  )
                );

            # For a private service's public resource, let anyone reach its
            # public paths, then refuse everything else. Pangolin checks the
            # rules from the lowest priority up, and stops at the first that
            # matches.
            resource_rule = lib.listToAttrs (
              lib.concatMap (
                resource:
                lib.imap1 (
                  priority: path:
                  lib.nameValuePair "${resource.subdomain}-${toString priority}" {
                    resource_id = resource.subdomain;
                    action = "ACCEPT";
                    match = "PATH";
                    value = path;
                    inherit priority;
                  }
                ) resource.publicPaths
                ++ [
                  (lib.nameValuePair "${resource.subdomain}-rest" {
                    resource_id = resource.subdomain;
                    action = "DROP";
                    match = "PATH";
                    value = "/*";
                    priority = lib.length resource.publicPaths + 1;
                  })
                ]
              ) (lib.filter (resource: resource.access == "private") public)
            );

            site_resource = lib.listToAttrs (
              map (
                resource:
                lib.nameValuePair resource.subdomain {
                  inherit (resource) name subdomain;
                  site_id = resource.site;
                  mode = "http";
                  domain_id = domain;
                  ssl = true;
                  scheme = "http";
                  destination = "127.0.0.1";
                  destination_port = resource.port;
                }
              ) private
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
              ) public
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

        # Copies Traefik's wildcard certificate for Pangolin, at boot and
        # whenever Traefik changes its file (e.g., when it renews the
        # certificate). Pangolin reads the copy every few seconds.
        #
        # The copy has just the wildcard certificate, under its wildcard name
        # only (*.<domain>). It leaves out the Let's Encrypt account key, which
        # Traefik's file holds too. Listing the certificate under one name
        # also avoids a Pangolin bug: with two names, Pangolin may send sites
        # the old certificate again after a renewal, until it restarts.
        systemd.paths.pangolin-acme-sync = {
          wantedBy = [ "multi-user.target" ];
          pathConfig.PathChanged = traefikAcme;
        };
        systemd.services.pangolin-acme-sync = {
          description = "Copy Traefik's wildcard certificate for Pangolin";
          wantedBy = [ "multi-user.target" ];
          after = [ "traefik.service" ];
          path = [ pkgs.jq ];
          serviceConfig.Type = "oneshot";
          script = ''
            if [[ ! -f ${traefikAcme} ]]; then
              echo "Traefik has no certificates yet"
              exit 0
            fi
            install -d -m 700 -o pangolin -g fossorial ${dirOf acmeCopy}
            tmp=$(mktemp ${acmeCopy}.XXXXXX)
            trap 'rm -f "$tmp"' EXIT
            # Fails if the file is mid-write; Traefik's next write to it
            # triggers this again
            if ! jq -e --arg main ${apex} --arg wildcard '*.${apex}' '
              [.[].Certificates[]? | select(.domain.main == $main and ((.domain.sans // []) | index($wildcard)))]
              | first
              | if . == null then error("no wildcard certificate yet") else . end
              | {letsencrypt: {Certificates: [{domain: {main: $wildcard}, certificate, key}]}}
            ' ${traefikAcme} >"$tmp"; then
              echo "No wildcard certificate in ${traefikAcme} yet"
              exit 0
            fi
            chown pangolin:fossorial "$tmp"
            mv "$tmp" ${acmeCopy}
            trap - EXIT
          '';
        };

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
              map (service: service.domain) (reachable ++ local)
            );
            others =
              lib.filter (name: !isAnonymous name) (ruleHosts ++ certHosts ++ pangolinDomains) ++ services;
            # Only Pangolin's sites can serve private services or public
            # paths, and this host isn't one
            localPrivate = lib.filter (service: service.access == "private" || service.pathAccess != { }) local;
            publicWithPaths = lib.filter (service: service.access == "public" && service.pathAccess != { }) (
              reachable ++ local
            );
            badPaths = lib.concatMap (
              service: lib.filter (path: !lib.hasPrefix "/" path) (lib.attrNames service.pathAccess)
            ) (reachable ++ local);
            names = lib.concatMapStringsSep ", " (service: service.name);
          in
          [
            {
              assertion = others == [ ];
              message = "Pangolin's host should serve only garden.domains.anonymous, but also serves: ${lib.concatStringsSep ", " (lib.unique others)}";
            }
            {
              assertion = localPrivate == [ ];
              message = "Services on ${host.name}, which runs Pangolin itself, can only be public, without pathAccess: ${names localPrivate}. Set access = \"public\".";
            }
            {
              assertion = publicWithPaths == [ ];
              message = "pathAccess can only make a private service's paths public, but these are public already: ${names publicWithPaths}.";
            }
            {
              assertion = badPaths == [ ];
              message = "Paths in pathAccess should start with /: ${lib.concatStringsSep ", " badPaths}";
            }
          ];

        warnings = map (
          service:
          "Pangolin won't serve ${service.name} (${service.domain}): ${service.site} doesn't run Newt."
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

          (lib.mapAttrs' (
            name: site: lib.nameValuePair "pangolin-site-${name}" { rekeyFile = site.secretRekeyFile; }
          ) sites)

          (lib.mapAttrs' (
            name: client: lib.nameValuePair "pangolin-client-${name}" { rekeyFile = client.secretRekeyFile; }
          ) clients)
        ];
      };
  };
}
