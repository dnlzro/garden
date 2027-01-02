{
  den,
  garden,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (den.lib.policy) pipe;

  description = ''
    What Pangolin's host gathers from the rest of the fleet: the Den
    attributes that hosts emit for Pangolin, and the policies that collect
    them from every host.

    - `pangolin-sites`: `services.newt` emits its host's site. Pangolin's host
      creates the sites.
    - `pangolin-clients`: `services.pangolin-cli` emits its host's machine
      client. Pangolin's host creates the clients.
    - `pangolin-resources`: any aspect with a service to serve emits it (like
      `core.sshd`, `services.pocket-id`, `services.bookorbit`, and
      `services.dawarich`). Pangolin's host serves them, directly or through
      a site's tunnel.

    `services.pangolin.resources` includes this aspect, so only Pangolin's
    host collects. Producers don't need to include it.
  '';
in
{
  garden.lib.pangolin = {
    # Pangolin's ID for garden.domains.anonymous. NixOS's Pangolin module lists
    # baseDomain in Pangolin's config under the name "domain1", and Pangolin
    # uses that name as the domain's ID.
    domainId = "domain1";

    # Where Pangolin's clients reach a host's TCP and UDP services, like
    # "aloe.internal". Pangolin wants an alias with at least one dot, and
    # .internal is reserved for private names, so it never clashes with a
    # public domain.
    hostDomain = "internal";
    hostAlias = host: "${host.hostName}.${garden.lib.pangolin.hostDomain}";
  };

  den.attributes.pangolin-sites = {
    description = ''
      Newt sites for Pangolin's host to create. `services.newt` emits one for
      its host. Pangolin's host deletes sites removed from this attribute, and
      leaves sites created in Pangolin's dashboard alone.
    '';
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          description = "Site name, also used as its `nice_id` in Pangolin. Must be unique.";
        };
        newtId = mkOption {
          type = types.strMatching "[a-z0-9]{15}";
          description = "Newt's ID, which isn't secret.";
        };
        secretRekeyFile = mkOption {
          type = types.path;
          description = ''
            Age-encrypted environment file containing `NEWT_SECRET` (as in
            `age.secrets.<name>.rekeyFile`). Pangolin's host decrypts its own
            copy and extracts `NEWT_SECRET` from it.
          '';
        };
      };
    };
  };

  den.attributes.pangolin-clients = {
    description = ''
      Machine clients for Pangolin's host to create. A machine client runs
      Pangolin's CLI with its own ID and secret instead of a user account, and
      can reach every private service. `services.pangolin-cli` emits one for
      its host. Pangolin's host deletes clients removed from this attribute.
    '';
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          description = "Client name shown in Pangolin. Must be unique.";
        };
        olmId = mkOption {
          type = types.strMatching "[a-z0-9]{15}";
          description = "The client's Olm ID, which isn't secret.";
        };
        secretRekeyFile = mkOption {
          type = types.path;
          description = ''
            Age-encrypted environment file containing `PANGOLIN_CLIENT_SECRET`
            (as in `age.secrets.<name>.rekeyFile`). Pangolin's host decrypts
            its own copy and extracts `PANGOLIN_CLIENT_SECRET` from it.
          '';
        };
      };
    };
  };

  den.attributes.pangolin-resources = {
    description = ''
      Services on this host for Pangolin to serve.

      An HTTP service needs a domain under `garden.domains.anonymous` and
      should listen only on `127.0.0.1`. `services.pangolin` serves its own
      host's HTTP services directly through Traefik (public only). On a host
      running `services.newt`, Pangolin's host serves them through Newt's
      tunnel:

        pangolin-resources = {
          name = "My App";
          domain = garden.domains.anonymous.my-app;
          port = 8080;
          # Private, except anyone can open links under /share
          pathAccess."/share/*" = "public";
        };

      A TCP or UDP service, such as SSH, has no domain and must stay private
      on a host running `services.newt`. Pangolin's host combines all of a
      host's TCP and UDP services into one private resource, reachable by
      Pangolin's clients at `garden.lib.pangolin.hostAlias` (such as
      `aloe.internal`):

        pangolin-resources = {
          name = "SSH";
          protocol = "tcp";
          port = 22;
        };

      A value can also be a function of `config`. Den evaluates it against the
      emitting host's config, not Pangolin's:

        pangolin-resources =
          { config, ... }:
          {
            name = "My App";
            domain = garden.domains.anonymous.my-app;
            port = config.services.my-app.port;
          };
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
          description = ''
            Domain to serve the service at, under `garden.domains.anonymous`.
            Required when `protocol = "http"`; must be `null` for `"tcp"` and
            `"udp"`.
          '';
        };
        port = mkOption {
          type = types.port;
          description = "Port the service listens on. HTTP services should listen only on `127.0.0.1`.";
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
            Who can reach the service:

            - `"private"`: only devices running a Pangolin client, signed in
              to an authorized Pangolin account or configured as a machine
              client (see `pangolin-clients`). Org admins and machine clients
              can reach every private service, and HTTP traffic goes over HTTPS
              through the tunnel.
            - `"public"`: anyone on the internet. HTTP only; required for
              services running on Pangolin's own host.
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
            Per-path overrides for `access`. Currently only `"public"` is
            supported, and only on a private HTTP service: anyone on the
            internet can reach the listed paths at the same domain, and
            Pangolin drops all other paths. Each path must start with `/`.

            A path can't be made private, because private access routes the
            whole service through the tunnel rather than matching paths.

            In a pattern, `*` matches any number of path segments
            (`"/share/*"` matches `/share`, `/share/a`, and `/share/a/b`) or
            part of one (`"/*.png"`). Query strings aren't matched.
          '';
        };
      };
    };
  };

  # Each policy collects its attribute from every host in the fleet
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

  # `pipe.withProvenance` wraps each value as `{ value; source; }`, so we know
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

  den.aspects.services.pangolin.fleet = {
    inherit description;

    includes = [
      den.policies.pangolin-sites-from-fleet
      den.policies.pangolin-clients-from-fleet
      den.policies.pangolin-resources-from-fleet
    ];
  };
}
