# Pangolin's checks (see ../flake-checks.nix for where each one goes):
#
# - terraform-provider-pangolin-schema-current: whether the provider's
#   schema.json, which the options are made from, is up to date
# - pangolin-runtime-schema-coverage: a table of which parts of the provider
#   we manage, and which we don't (and why)
# - pangolin-runtime-options-doc: the options made from the provider's schema,
#   as options.json. Build it before and after a change and diff the two, to
#   see what options were added, removed or changed.
# - pangolin-runtime: starts Pangolin with the org, sites, services, rules,
#   private services and machine clients in ./fixtures.nix, and waits for
#   declarative-pangolin to create them. Then asks Pangolin's API what
#   actually exists, rather than trusting what OpenTofu thinks it did. Only on
#   x86_64-linux; see below.
#
# Based on declarative-runtime's lldap checks; see:
# https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/services/lldap/checks.nix
{
  pkgs,
  # What ./module.nix and ./lib.nix take: declarative-runtime, nix-tf-schema
  # and provider
  sources,
}:
let
  inherit (pkgs) lib;
  module = import ./module.nix sources;
  tflib = import ./lib.nix (sources // { inherit pkgs; });
  reports = import "${sources.declarative-runtime}/modules/lib/schema-report.nix" { inherit pkgs; };

  fixtures = import ./fixtures.nix;
  # An API key is <ID>.<secret>. Pangolin wants the ID to be exactly 15
  # lowercase letters and digits.
  apiKeyId = "testkeyhackme00";
  apiKeySecret = "api-key-secret-hackme";
  apiKey = "${apiKeyId}.${apiKeySecret}";
  org = fixtures.org.org_id;
  adminEmail = "admin@example.test";
  # With a $ and quotes, to check it's passed on as it is, not as shell
  adminPassword = "Hackme-$HOME-'1\"";
  newtSecret = "newt-secret-hackme-hackme";
  newNewtSecret = "new-newt-secret-hackme-hackme";
  clientSecret = "client-secret-hackme-hackme";
  integrationAPI = "http://127.0.0.1:3003/v1";
  dashboardAPI = "http://127.0.0.1:3000/api/v1";
in
{
  terraform-provider-pangolin-schema-current = sources.provider.tests.schema-current;

  pangolin-runtime-schema-coverage = reports.mkCoverageReport {
    name = "pangolin";
    inherit (tflib) coverage;
  };

  pangolin-runtime-options-doc =
    (pkgs.nixosOptionsDoc {
      inherit
        (lib.evalModules {
          modules = [ { options.services.pangolin.runtime = tflib.resourceOptions; } ];
        })
        options
        ;
      warningsAreErrors = true;
    }).optionsJSON;
}
# NixOS tests only run on x86_64-linux: they need a Linux machine that can run
# VMs, and nixbuild.net can't run aarch64 ones
// lib.optionalAttrs (pkgs.stdenv.hostPlatform.system == "x86_64-linux") {
  pangolin-runtime = pkgs.testers.runNixOSTest {
    name = "declarative-pangolin";

    nodes.machine =
      { lib, pkgs, ... }:
      let
        # A later version of the config: the Photos service is gone, and Wiki
        # moved to a different port
        changed = {
          services.pangolin.runtime = {
            resource = lib.mkForce { inherit (fixtures.resource) wiki; };
            target = lib.mkForce {
              wiki = fixtures.target.wiki // {
                port = 3002;
              };
            };
          };
        };
        # The later version again, but the site's Newt secret has changed
        rotated = {
          imports = [ changed ];
          services.pangolin.runtime.site.home.newt_secretFile =
            lib.mkForce "/etc/pangolin-site-home-new-secret";
        };
      in
      {
        imports = [ module ];

        environment.systemPackages = [
          pkgs.curl
          pkgs.jq
        ];

        # Fake secrets, in place of the ones agenix would decrypt on a real host
        environment.etc = {
          "pangolin.env".text = ''
            SERVER_SECRET=server-secret-hackme-hackme
            PANGOLIN_ROOT_API_KEY=${apiKey}
          '';
          # Written like Newt's own settings file (NEWT_SECRET=...), to check the
          # secret can be picked out of it, like the API key from pangolin.env
          "pangolin-site-home-secret".text = ''
            NEWT_SECRET=${newtSecret}
          '';
          "pangolin-admin".text = ''
            PANGOLIN_ADMIN_EMAIL=${adminEmail}
            PANGOLIN_ADMIN_PASSWORD=${adminPassword}
          '';
          # Written like the CLI's environment file, to check the secret can be
          # picked out of it
          "pangolin-client-laptop-env".text = ''
            PANGOLIN_CLIENT_SECRET=${clientSecret}
          '';
          # A replacement secret, written on its own, to check that works too
          "pangolin-site-home-new-secret".text = newNewtSecret;
        };

        services.pangolin = {
          enable = true;
          baseDomain = "example.test";
          letsEncryptEmail = "";
          environmentFile = "/etc/pangolin.env";
          settings = {
            flags.enable_integration_api = true;
            server.integration_port = 3003;
          };
          runtime = {
            enable = true;
            tokenFile = "/etc/pangolin.env";
            grantTokenActions = true;
            adminCredentialsFile = "/etc/pangolin-admin";
          }
          // fixtures;
        };

        # Wait until Pangolin can make sites, before OpenTofu tries. That needs
        # Gerbil (Pangolin's tunnel server) to be running and registered with
        # Pangolin as an exit node. On a real host, OpenTofu's retries cover
        # this.
        systemd.services.pangolin-test-setup = {
          description = "Wait for Gerbil to register with Pangolin";
          after = [ "pangolin.service" ];
          requires = [ "pangolin.service" ];
          requiredBy = [ "declarative-pangolin.service" ];
          before = [ "declarative-pangolin.service" ];
          path = [
            pkgs.curl
            pkgs.sqlite
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            # Runs as Pangolin's user so it can read Pangolin's database
            User = "pangolin";
            Group = "fossorial";
          };
          script = ''
            curl --fail --silent --show-error --output /dev/null \
              --retry 60 --retry-connrefused --retry-delay 2 ${integrationAPI}/

            for _ in $(seq 60); do
              nodes=$(sqlite3 -cmd '.timeout 10000' /var/lib/pangolin/config/db/db.sqlite \
                "SELECT count(*) FROM exitNodes")
              if [[ $nodes -gt 0 ]]; then
                exit 0
              fi
              sleep 2
            done
            echo "Gerbil never added an exit node" >&2
            exit 1
          '';
        };

        specialisation = {
          changed.configuration = changed;
          rotated.configuration = rotated;
          # The rotated version again, but the org's subnet has changed, which
          # means replacing the org
          orgReplaced.configuration = {
            imports = [ rotated ];
            services.pangolin.runtime.org.subnet = lib.mkForce "100.90.129.0/24";
          };
        };

        virtualisation.memorySize = 2048;
      };

    testScript = ''
      import json

      def api(path):
          return json.loads(machine.succeed(
              f"curl -fsS -H 'Authorization: Bearer ${apiKey}' ${integrationAPI}{path}"
          ))["data"]

      def newt_token_status(newt_id, secret):
          return machine.succeed(
              "curl -s -o /dev/null -w '%{http_code}' "
              "-H 'Content-Type: application/json' -H 'X-CSRF-Token: x-csrf-protection' "
              f"-d '{json.dumps({'newtId': newt_id, 'secret': secret})}' "
              "${dashboardAPI}/auth/newt/get-token"
          ).strip()

      def olm_token_status(olm_id, secret):
          return machine.succeed(
              "curl -s -o /dev/null -w '%{http_code}' "
              "-H 'Content-Type: application/json' -H 'X-CSRF-Token: x-csrf-protection' "
              f"-d '{json.dumps({'olmId': olm_id, 'secret': secret})}' "
              "${dashboardAPI}/auth/olm/get-token"
          ).strip()

      def resources():
          return {r["name"]: r for r in api("/org/${org}/resources")["resources"]}

      def targets(resource):
          return api(f"/resource/{resource['resourceId']}/targets")["targets"]

      def rules(resource):
          found = api(f"/resource/{resource['resourceId']}/rules")["rules"]
          return sorted(
              [(r["priority"], r["action"], r["match"], r["value"]) for r in found]
          )

      def private_resources():
          found = api("/org/${org}/site-resources")["siteResources"]
          return {r["name"]: r for r in found}

      def last_apply():
          lines = machine.succeed(
              "journalctl -u declarative-pangolin.service --no-pager --output=cat "
              "| grep 'Apply complete'"
          ).strip().splitlines()
          assert lines, "no 'Apply complete!' line in the journal"
          return lines[-1]

      machine.start()
      machine.wait_for_unit("declarative-pangolin.service")

      with subtest("the admin can sign in with the password from the file"):
          def sign_in(password):
              return machine.succeed(
                  "curl -s -o /dev/null -w '%{http_code}' "
                  "-H 'Content-Type: application/json' -H 'X-CSRF-Token: x-csrf-protection' "
                  "-d @- ${dashboardAPI}/auth/login <<'EOF'\n"
                  + json.dumps({"email": "${adminEmail}", "password": password})
                  + "\nEOF"
              ).strip()
          assert sign_in(${builtins.toJSON adminPassword}) == "200"
          assert sign_in("Wrong-password-1") != "200"

      with subtest("the org exists, owned by the admin"):
          found = api("/org/${org}")["org"]
          assert (found["name"], found["subnet"]) == ("${fixtures.org.name}", "${fixtures.org.subnet}"), found
          owners = machine.succeed(
              "${pkgs.sqlite}/bin/sqlite3 /var/lib/pangolin/config/db/db.sqlite "
              "\"SELECT email FROM user JOIN userOrgs ON user.id = userOrgs.userId "
              "WHERE orgId = '${org}' AND isOwner\""
          ).split()
          assert owners == ["${adminEmail}"], owners

      with subtest("site exists, as set in Nix"):
          sites = [s["niceId"] for s in api("/org/${org}/sites")["sites"]]
          assert sites == ["home"], sites
          home = api("/org/${org}/site/home")
          assert home["type"] == "newt", home
          assert home["newtId"] == "${fixtures.site.home.newt_id}", home

      with subtest("Newt can sign in with the secret from its file, and not without"):
          status = newt_token_status("${fixtures.site.home.newt_id}", "${newtSecret}")
          assert status == "200", status
          status = newt_token_status("${fixtures.site.home.newt_id}", "wrong-secret-wrong-secret")
          assert status != "200", status

      with subtest("resources exist, with no Pangolin sign-in in front"):
          found = resources()
          assert sorted(found) == ["Photos", "Wiki"], list(found)
          wiki, photos = found["Wiki"], found["Photos"]
          assert wiki["fullDomain"] == "wiki.example.test", wiki
          assert photos["fullDomain"] == "photos.example.test", photos
          assert not wiki["sso"] and not photos["sso"], (wiki, photos)

      with subtest("each resource sends traffic to its port on the site"):
          for resource, port in [(wiki, 3000), (photos, 3001)]:
              found = targets(resource)
              assert len(found) == 1, found
              target = found[0]
              assert target["siteId"] == home["siteId"], target
              assert (target["method"], target["ip"], target["port"]) == ("http", "127.0.0.1", port), target

      with subtest("Wiki lets anyone see /public, and drops everything else"):
          detail = api(f"/resource/{wiki['resourceId']}")
          assert detail["applyRules"], detail
          found = rules(wiki)
          assert found == [
              (1, "ACCEPT", "PATH", "/public/*"),
              (2, "DROP", "PATH", "/*"),
          ], found
          assert rules(photos) == [], rules(photos)

      with subtest("the private service exists, served over HTTPS by its site"):
          found = private_resources()
          assert list(found) == ["Notes"], list(found)
          notes = found["Notes"]
          assert notes["mode"] == "http", notes
          assert notes["ssl"], notes
          assert notes["fullDomain"] == "notes.example.test", notes
          assert (notes["destination"], notes["destinationPort"]) == ("127.0.0.1", 3003), notes
          assert notes["siteIds"] == [home["siteId"]], notes

      with subtest("the machine client exists, and can reach Notes"):
          found = api("/org/${org}/clients")["clients"]
          assert [c["name"] for c in found] == ["Laptop"], found
          laptop = found[0]
          clients = api(f"/site-resource/{notes['siteResourceId']}/clients")["clients"]
          assert [c["clientId"] for c in clients] == [laptop["clientId"]], clients

      with subtest("the client can sign in with the secret from its file, and not without"):
          status = olm_token_status("${fixtures.client.laptop.olm_id}", "${clientSecret}")
          assert status == "200", status
          status = olm_token_status("${fixtures.client.laptop.olm_id}", "wrong-secret-wrong-secret")
          assert status != "200", status

      with subtest("no secrets in the generated config"):
          tfjson = machine.succeed("cat /var/lib/pangolin/declarative-terraform/main.tf.json")
          for secret in ["${apiKeySecret}", "${newtSecret}", "${clientSecret}"]:
              assert secret not in tfjson, f"{secret} leaked into main.tf.json"

      with subtest("state belongs to pangolin and nobody else"):
          owner, mode = machine.succeed(
              "stat -c '%U %a' /var/lib/pangolin/declarative-terraform/terraform.tfstate"
          ).split()
          assert (owner, mode) == ("pangolin", "600"), (owner, mode)

      with subtest("applying again changes nothing"):
          machine.succeed("systemctl restart declarative-pangolin.service")
          assert "0 added, 0 changed, 0 destroyed" in last_apply(), last_apply()

      with subtest("removing a resource deletes it, and changing a target changes it in place"):
          machine.succeed(
              "/run/booted-system/specialisation/changed/bin/switch-to-configuration test"
          )
          machine.wait_for_unit("declarative-pangolin.service")
          assert "0 added, 1 changed, 2 destroyed" in last_apply(), last_apply()
          found = resources()
          assert list(found) == ["Wiki"], list(found)
          assert [t["port"] for t in targets(found["Wiki"])] == [3002], targets(found["Wiki"])

      with subtest("a new Newt secret replaces the site, and its target comes back"):
          # The switch may say a service failed (exit code 4). That's expected:
          # changing the secret makes Pangolin delete the site and make a new
          # one, which deletes the Wiki target along with it. OpenTofu then
          # fails trying to update that target, and on its automatic retry
          # creates it again.
          status, output = machine.execute(
              "/run/booted-system/specialisation/rotated/bin/switch-to-configuration test"
          )
          assert status in (0, 4), output
          machine.wait_until_succeeds("systemctl is-active --quiet declarative-pangolin.service")
          sites = api("/org/${org}/sites")["sites"]
          assert [s["niceId"] for s in sites] == ["home"], sites
          assert sites[0]["siteId"] != home["siteId"], "the site wasn't replaced"
          status = newt_token_status("${fixtures.site.home.newt_id}", "${newNewtSecret}")
          assert status == "200", status
          status = newt_token_status("${fixtures.site.home.newt_id}", "${newtSecret}")
          assert status != "200", status
          found = targets(resources()["Wiki"])
          assert [(t["siteId"], t["port"]) for t in found] == [(sites[0]["siteId"], 3002)], found
          found = private_resources()
          assert [r["siteIds"] for r in found.values()] == [[sites[0]["siteId"]]], found
          notes = found["Notes"]
          clients = api(f"/site-resource/{notes['siteResourceId']}/clients")["clients"]
          assert [c["clientId"] for c in clients] == [laptop["clientId"]], clients

      with subtest("OpenTofu refuses to replace the org, and the deploy doesn't wait forever"):
          # The switch reports declarative-pangolin as failed, rather than
          # waiting for its retries (which fail too)
          status, output = machine.execute(
              "/run/booted-system/specialisation/orgReplaced/bin/switch-to-configuration test 2>&1",
              timeout=300,
          )
          assert status == 4, output
          assert "declarative-pangolin.service" in output, output
          assert "pangolin_org.this has prevent_destroy set" in machine.succeed(
              "journalctl -u declarative-pangolin.service --no-pager --output=cat"
          )
          found = api("/org/${org}")["org"]
          assert found["subnet"] == "${fixtures.org.subnet}", found
          assert [s["niceId"] for s in api("/org/${org}/sites")["sites"]] == ["home"]
    '';
  };
}
