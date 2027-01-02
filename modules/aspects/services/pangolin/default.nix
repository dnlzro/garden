{
  den,
  garden,
  lib,
  ...
}:
let
  org = "default";
  domain = garden.lib.pangolin.domainId;
  apex = garden.domains.anonymous."@";
in
{
  # My fork, with the Pangolin and Pocket ID runtimes, until they're upstream
  flake-file.inputs.declarative-runtime.url = "github:dnlzro/declarative-runtime/dogfood";

  den.aspects.services.pangolin = {
    description = ''
      Runs Pangolin, with Traefik in front of it and a wildcard certificate
      for `garden.domains.anonymous`. `services.pangolin.resources` sets up
      what it serves.
    '';

    includes = [ den.aspects.services.pangolin.resources ];

    # Traefik and Gerbil keep theirs in here too
    persist = "/var/lib/pangolin";

    nixos =
      { config, pkgs, ... }:
      let
        inherit (config.services.pangolin) dataDir;
        # Where Traefik keeps its certificates (set by NixOS's Pangolin
        # module), and Pangolin's copy (see pangolin-acme-sync below)
        traefikAcme = "${dataDir}/config/letsencrypt/acme.json";
        acmeCopy = "${dataDir}/config/acme-sync/acme.json";
      in
      {
        imports = [
          (garden.lib.requireInput "declarative-runtime" "services.pangolin").nixosModules.pangolin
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

          # Community Edition ignores this until fosrl/pangolin#4343 ships
          settings.flags.disable_private_http_placeholder = true;

          # Pangolin adds a placeholder Traefik route for each private
          # service's domain. Have those use the wildcard certificate: a
          # certificate of their own would put their domains in public
          # certificate logs.
          settings.traefik.prefer_wildcard_cert = true;

          settings.flags.disable_enterprise_features = true;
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
          };
        };

        # Porkbun API keys (`PORKBUN_API_KEY` and `PORKBUN_SECRET_API_KEY`),
        # which Traefik uses for the wildcard certificate's DNS challenge
        services.traefik.environmentFiles = [ config.age.secrets.pangolin-traefik-env.path ];

        services.traefik.dynamicConfigOptions.http = {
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
        };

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
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.getExe (
              pkgs.writeShellApplication {
                name = "pangolin-acme-sync";
                runtimeInputs = [ pkgs.jq ];
                runtimeEnv = {
                  TRAEFIK_ACME = traefikAcme;
                  ACME_COPY = acmeCopy;
                  DOMAIN = apex;
                };
                # jq programs use their own $variables
                excludeShellChecks = [ "SC2016" ];
                text = builtins.readFile ./acme-sync.bash;
              }
            );
          };
        };

        # NixOS's Pangolin module gives Gerbil (Pangolin's tunnel server)
        # pangolin-env too. Gerbil doesn't need anything in it, and the file
        # holds the root API key, so take it away.
        systemd.services.gerbil.serviceConfig.EnvironmentFile = lib.mkForce [ ];

        # Otherwise, dhcpcd can take Gerbil's tunnel address away when it
        # restarts. Gerbil only sets the address when it creates the interface,
        # so it would stay gone until a reboot, and Newt's pings would fail.
        networking.dhcpcd.denyInterfaces = [ "wg0" ];

        # Pangolin's main branch has both fixes, so any release after 1.28.3
        # should too. This is a warning, not an assertion, so that it doesn't
        # hold back nixpkgs updates.
        warnings =
          lib.optional
            (
              config.services.pangolin.runtime.grantTokenActions
              && lib.versionOlder "1.28.3" config.services.pangolin.package.version
            )
            ''
              Pangolin ${config.services.pangolin.package.version} should include the fixes for:
              - https://github.com/fosrl/pangolin/issues/4341: drop runtime.grantTokenActions (and the option itself from declarative-runtime)
              - https://github.com/fosrl/pangolin/issues/4343: disable_private_http_placeholder now works; check whether settings.traefik.prefer_wildcard_cert is still needed
              Then remove this warning.
            '';

        age.secrets = {
          pangolin-traefik-env.rekeyFile = ./traefik-env.age;
          pangolin-env = {
            rekeyFile = ./env.age;
            # Pangolin adds `PANGOLIN_ROOT_API_KEY` to its database at
            # startup. The runtime above grants that key every action, and
            # signs in with it. The key is `<ID>.<secret>`, and Pangolin
            # wants the ID to be 15 lowercase letters and digits. The ID
            # stays fixed, so when the secret is regenerated, Pangolin
            # overwrites the old key rather than adding a second one.
            generator.script =
              { pkgs, ... }:
              ''
                echo "SERVER_SECRET=$(${lib.getExe pkgs.openssl} rand -hex 32)"
                echo "PANGOLIN_ROOT_API_KEY=nixosrootapikey.$(${lib.getExe pkgs.openssl} rand -hex 32)"
              '';
          };

          # The admin account's email and password (see
          # adminCredentialsFile). The email doesn't have to receive mail.
          # Pangolin wants the password to have an uppercase and a
          # lowercase letter, a digit, and a special character, which the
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
        };
      };
  };
}
