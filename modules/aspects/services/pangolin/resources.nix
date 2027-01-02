{
  den,
  garden,
  lib,
  ...
}:
let
  # Pangolin's ID for garden.domains.anonymous
  domain = garden.lib.pangolin.domainId;
  apex = garden.domains.anonymous."@";
in
{
  den.aspects.services.pangolin.resources = {
    description = ''
      What Pangolin serves: turns the sites, clients, and services that
      `services.pangolin.fleet` gathers into Pangolin's own records, and into
      Traefik routes for the services on Pangolin's own host. It fails for
      services that Pangolin can't serve as asked.

      `services.pangolin` includes this aspect.
    '';

    includes = [ den.aspects.services.pangolin.fleet ];

    nixos =
      {
        config,
        host,
        pangolin-sites,
        pangolin-clients,
        pangolin-resources,
        ...
      }:
      let
        byName =
          attribute: items:
          let
            duplicates = lib.attrNames (
              lib.filterAttrs (_: named: lib.length named > 1) (lib.groupBy (item: item.name) items)
            );
          in
          lib.throwIf (duplicates != [ ])
            "More than one ${attribute} value has these names: ${lib.concatStringsSep ", " duplicates}"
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
        services.pangolin.runtime = {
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

        # Serve this host's own services straight through Traefik, since they
        # don't need a tunnel. The wildcard certificate covers them.
        services.traefik.dynamicConfigOptions.http = lib.mkMerge (
          map (service: {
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
          ];

        warnings = map (
          service:
          "Pangolin won't serve ${service.name} (${service.domain}): ${service.site} doesn't run Newt."
        ) unreachable;

        age.secrets =
          (lib.mapAttrs' (
            name: site: lib.nameValuePair "pangolin-site-${name}" { rekeyFile = site.secretRekeyFile; }
          ) sites)
          // (lib.mapAttrs' (
            name: client: lib.nameValuePair "pangolin-client-${name}" { rekeyFile = client.secretRekeyFile; }
          ) clients);
      };
  };
}
