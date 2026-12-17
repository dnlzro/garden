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

  org = "default";
  # Pangolin's ID for garden.domains.anonymous. NixOS's Pangolin module lists
  # baseDomain in Pangolin's config under the name "domain1", and Pangolin uses
  # that name as the domain's ID.
  domain = "domain1";
  apex = garden.domains.anonymous."@";
in
{
  flake-file.inputs.declarative-runtime.url = "github:applicative-systems/declarative-runtime";

  # Where Pangolin's clients reach a host's TCP and UDP services (see
  # pangolin-resources), like
  # "aloe.internal". Pangolin wants an alias with at least one dot, and
  # .internal is reserved for private names, so it never clashes with a
  # public domain.
  garden.lib.pangolin = {
    hostDomain = "internal";
    hostAlias = host: "${host.hostName}.${garden.lib.pangolin.hostDomain}";
  };

  # TODO: Improve (unslop) the quirk and option descriptions

  den.quirks.pangolin-sites = {
    description = ''
      Sites to create in Pangolin, from any host. The newt aspect emits its
      host's site. Pangolin's host leaves sites made in Pangolin's dashboard
      alone, but deletes ones removed from here.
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
            Newt's environment file, with NEWT_SECRET, as a secret file (like
            age.secrets.<name>.rekeyFile). Pangolin's host decrypts its own
            copy and takes the secret out of it.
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
      aspect emits its host's client. Pangolin's host deletes clients removed
      from here.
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
            The CLI's environment file, with PANGOLIN_CLIENT_SECRET, as a secret
            file (like age.secrets.<name>.rekeyFile). Pangolin's host decrypts
            its own copy and takes the secret out of it.
          '';
        };
      };
    };
  };

  den.quirks.pangolin-resources = {
    description = ''
      Services on this host for Pangolin to serve.

      An HTTP service gets its own domain under garden.domains.anonymous.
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

      A TCP or UDP service, like SSH, has no domain. Pangolin's clients reach
      it at the host's alias (garden.lib.pangolin.hostAlias, like
      aloe.internal), so it can only be private, and only on a host that runs
      Newt. Pangolin's host puts all of a host's TCP and UDP services in one
      private resource.

        pangolin-resources = {
          name = "SSH";
          protocol = "tcp";
          port = 22;
        };

      An HTTP service should listen only on 127.0.0.1.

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
        protocol = mkOption {
          type = types.enum [
            "http"
            "tcp"
            "udp"
          ];
          default = "http";
          description = "Protocol the service uses.";
        };
        domain = mkOption {
          type = types.nullOr types.str;
          default = null;
          description = "Domain to serve it at, from garden.domains.anonymous. Only for HTTP, which needs one.";
        };
        port = mkOption {
          type = types.port;
          description = "Port it listens on (for HTTP, on 127.0.0.1).";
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

  # `pipe.withProvenance` wraps each quirk as `{ value; source; }`, so we know
  # which host emitted it.
  #
  # NOTE: `pipe.withProvenance` has to be the last pipe. Pipes after it expect
  # Den's internal tagging, which it replaces with `{ value; source; }`, so
  # they fail.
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
        # Prefixed, so it can't clash with an HTTP resource's subdomain
        hostResourceId = resource: "host-${resource.site}";
        clients = byName "pangolin-clients" pangolin-clients;
        # Every service from every host, with `site` set to the host it's on
        everything = map (
          { value, source }:
          value
          // {
            site = source.host.name;
            siteHost = source.host;
          }
        ) pangolin-resources;
        isHttp = resource: resource.protocol == "http";
        # HTTP services without a domain fail the assertion below
        all = lib.filter (resource: isHttp resource && resource.domain != null) everything;
        # TCP and UDP services. Pangolin's own host needs no tunnel to them,
        # and a host without Newt has none, so leave both out quietly.
        ports = lib.filter (resource: !isHttp resource && resource.site != host.name) everything;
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
        # Each host with a site and some TCP or UDP services, as one private
        # resource:
        # { name = "aloe"; services = [ "SSH" ]; alias = "aloe.internal"; tcp = [ 22 ]; udp = [ ]; }
        hostResources = lib.mapAttrsToList (
          site: services:
          let
            portsFor =
              protocol:
              lib.sort lib.lessThan (
                lib.unique (
                  map (service: service.port) (lib.filter (service: service.protocol == protocol) services)
                )
              );
          in
          {
            inherit site;
            services = lib.unique (map (service: service.name) services);
            alias = garden.lib.pangolin.hostAlias (lib.head services).siteHost;
            tcp = portsFor "tcp";
            udp = portsFor "udp";
          }
        ) (lib.groupBy (service: service.site) (lib.filter hasSite ports));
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
          openFirewall = lib.mkDefault true;
          # Let's Encrypt doesn't send emails anymore, so no address is needed
          letsEncryptEmail = lib.mkDefault "";
          environmentFile = config.age.secrets.pangolin-env.path;

          # Get one wildcard certificate (`*.baseDomain`) for every subdomain.
          # A certificate per subdomain would put each one in public
          # certificate logs. Let's Encrypt only issues a wildcard after a DNS
          # challenge, which Traefik answers through Porkbun's API.
          dnsProvider = "porkbun";
          settings.domains.${domain}.prefer_wildcard_cert = true;

          # Pangolin reads Traefik's wildcard certificate and sends it to sites,
          # which serve private services over HTTPS with it. Only Traefik can
          # read Traefik's file, so pangolin-acme-sync (below) makes Pangolin a
          # copy.
          settings.flags.enable_acme_cert_sync = true;
          settings.acme.acme_json_path = acmeCopy;
          settings.flags.disable_private_http_placeholder = true;
          # Pangolin adds a placeholder Traefik route for each private
          # service's domain. Have those use the wildcard certificate: a
          # certificate of their own would put their domains in public
          # certificate logs.
          settings.traefik.prefer_wildcard_cert = true;

          settings.flags.disable_enterprise_features = true;

          # The runtime below uses Pangolin's integration API
          settings.flags.enable_integration_api = true;

          settings.app = {
            # Don't announce new releases; Nix decides which version we run
            notifications.new_releases = false;
            notifications.product_updates = false;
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
              # Pangolin's dashboard picks these for every new org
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

            site_resource_client = lib.listToAttrs (
              lib.concatMap (
                client:
                map (
                  id:
                  lib.nameValuePair "${client}-${id}" {
                    site_resource_id = id;
                    client_id = client;
                  }
                ) (map (resource: resource.subdomain) private ++ map hostResourceId hostResources)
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
              ++ map (
                resource:
                lib.nameValuePair (hostResourceId resource) {
                  name = "${resource.site} (${lib.concatStringsSep ", " resource.services})";
                  inherit (resource) alias;
                  site_id = resource.site;
                  # The whole host, as seen from Newt, limited to its ports
                  mode = "host";
                  destination = "127.0.0.1";
                  tcp_port_range = lib.concatMapStringsSep "," toString resource.tcp;
                  udp_port_range = lib.concatMapStringsSep "," toString resource.udp;
                }
              ) hostResources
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

        # Porkbun API keys (`PORKBUN_API_KEY` and `PORKBUN_SECRET_API_KEY`),
        # which Traefik uses for the wildcard certificate's DNS challenge
        services.traefik.environmentFiles = [ config.age.secrets.pangolin-traefik-env.path ];

        services.traefik.dynamicConfigOptions.http = lib.mkMerge (
          [
            {
              # NixOS's Pangolin module asks for the base domain and the
              # wildcard as two certificates, and the wildcard one has no
              # `main`, which Traefik rejects. Ask for one certificate for the
              # base domain that also covers the wildcard.
              routers.next-router.tls.domains = lib.mkForce [
                {
                  main = apex;
                  sans = [ "*.${apex}" ];
                }
              ];

              # NixOS's Pangolin module has Traefik serve Pangolin's integration
              # API publicly, at `api.<baseDomain>`, to anyone with an API key.
              # The runtime talks to Pangolin directly, not through Traefik, so
              # let only this host through.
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
            notSubdomains = lib.filter (name: !lib.hasSuffix ".${apex}" name) (
              map (service: service.domain) (reachable ++ local)
            );
            others =
              lib.filter (name: !isAnonymous name) (ruleHosts ++ certHosts ++ pangolinDomains) ++ notSubdomains;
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
            httpWithoutDomain = lib.filter (service: isHttp service && service.domain == null) everything;
            # Only an HTTP service has a domain, so only it can be public or
            # have paths
            portsWithHttpOptions = lib.filter (
              service:
              !isHttp service
              && (service.domain != null || service.access != "private" || service.pathAccess != { })
            ) everything;
          in
          [
            {
              assertion = httpWithoutDomain == [ ];
              message = "HTTP services need a domain: ${names httpWithoutDomain}.";
            }
            {
              assertion = portsWithHttpOptions == [ ];
              message = "TCP and UDP services can't have a domain, public access, or pathAccess: ${names portsWithHttpOptions}.";
            }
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
            {
              # Pangolin's main branch has both fixes, so any release after
              # 1.28.3 should too
              assertion =
                !(
                  config.services.pangolin.runtime.grantTokenActions
                  && lib.versionOlder "1.28.3" config.services.pangolin.package.version
                );
              message = ''
                Pangolin ${config.services.pangolin.package.version} should include the fixes for:
                - https://github.com/fosrl/pangolin/issues/4341: drop runtime.grantTokenActions (and the option itself from _runtime/module.nix)
                - https://github.com/fosrl/pangolin/issues/4343: disable_private_http_placeholder now works; check whether settings.traefik.prefer_wildcard_cert is still needed
                Then remove this assertion.
              '';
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
              # Pangolin adds `PANGOLIN_ROOT_API_KEY` to its database at
              # startup. The runtime above grants that key every action, and
              # signs in with it. The key is `<ID>.<secret>`, and Pangolin wants the ID
              # to be 15 lowercase letters and digits. The ID stays fixed, so
              # when the secret is regenerated, Pangolin overwrites the old key
              # rather than adding a second one.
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
