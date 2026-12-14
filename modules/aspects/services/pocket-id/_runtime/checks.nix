# Pocket ID's checks (see ../flake-checks.nix for where each one goes):
#
# - terraform-provider-pocketid-schema-current: whether the provider's
#   schema.json, which the options are made from, is up to date
# - pocket-id-runtime-schema-coverage: a table of which parts of the provider
#   we manage, and which we don't (and why)
# - pocket-id-runtime-options-doc: the options made from the provider's
#   schema, as options.json. Build it before and after a change and diff the
#   two, to see what options were added, removed or changed.
# - pocket-id-runtime: starts Pocket ID with ./fixtures.nix, waits for
#   declarative-pocket-id to apply it, then checks the result through Pocket
#   ID's API rather than OpenTofu's state. Only on x86_64-linux; see below.
#
# Based on declarative-runtime's lldap checks; see:
# https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/services/lldap/checks.nix
{
  pkgs,
  # What ./module.nix and ./lib.nix take: declarative-runtime, nix-tf-schema
  # and provider
  sources,
  # Pocket ID itself, or null where it isn't packaged
  package,
}:
let
  inherit (pkgs) lib;
  module = import ./module.nix sources;
  tflib = import ./lib.nix (sources // { inherit pkgs; });
  reports = import "${sources.declarative-runtime}/modules/lib/schema-report.nix" { inherit pkgs; };

  fixtures = import ./fixtures.nix;
  # NOTE: Pocket ID wants at least 16 characters for each of these
  apiKey = "api-key-hackme-hackme";
  encryptionKey = "encryption-key-hackme";
  clientSecret = "web-app-secret-hackme";
in
{
  terraform-provider-pocketid-schema-current = sources.provider.tests.schema-current;

  pocket-id-runtime-schema-coverage = reports.mkCoverageReport {
    name = "pocket-id";
    inherit (tflib) coverage;
  };

  pocket-id-runtime-options-doc =
    (pkgs.nixosOptionsDoc {
      inherit
        (lib.evalModules {
          modules = [ { options.services.pocket-id.runtime = tflib.resourceOptions; } ];
        })
        options
        ;
      warningsAreErrors = true;
    }).optionsJSON;
}
# NixOS tests only run on x86_64-linux: they need a Linux machine that can run
# VMs, and nixbuild.net can't run aarch64 ones
// lib.optionalAttrs (package != null && pkgs.stdenv.hostPlatform.system == "x86_64-linux") {
  pocket-id-runtime = pkgs.testers.runNixOSTest {
    name = "declarative-pocket-id";

    nodes.machine =
      { lib, pkgs, ... }:
      {
        imports = [ module ];

        environment.systemPackages = [
          pkgs.curl
          pkgs.jq
        ];

        # Stand-ins for agenix secrets
        environment.etc = {
          "pocket-id-api-key".text = apiKey;
          "pocket-id-encryption-key".text = encryptionKey;
          "pocket-id-web-app-secret".text = clientSecret;
        };

        services.pocket-id = {
          enable = true;
          inherit package;
          settings = {
            APP_URL = "http://localhost:1411";
            ANALYTICS_DISABLED = true;
            VERSION_CHECK_DISABLED = true;
          };
          credentials = {
            ENCRYPTION_KEY = "/etc/pocket-id-encryption-key";
            STATIC_API_KEY = "/etc/pocket-id-api-key";
          };
          runtime = {
            enable = true;
          }
          // fixtures;
        };

        # The same, minus the public client; i.e., check that removing a client
        # from Nix deletes it
        specialisation.without-phone-app.configuration = {
          services.pocket-id.runtime.client = lib.mkForce { inherit (fixtures.client) web-app; };
        };

        virtualisation.memorySize = 2048;
      };

    testScript = ''
      import json

      def api(path):
          return json.loads(machine.succeed(
              f"curl -fsS -H 'X-API-Key: ${apiKey}' http://localhost:1411/api{path}"
          ))

      def token_status(secret):
          return machine.succeed(
              "curl -s -o /dev/null -w '%{http_code}' "
              f"-u 'web-app:{secret}' -d grant_type=client_credentials "
              "http://localhost:1411/api/oidc/token"
          ).strip()

      def last_apply():
          lines = machine.succeed(
              "journalctl -u declarative-pocket-id.service --no-pager --output=cat "
              "| grep 'Apply complete'"
          ).strip().splitlines()
          assert lines, "no 'Apply complete!' line in the journal"
          return lines[-1]

      machine.start()
      machine.wait_for_unit("declarative-pocket-id.service")

      with subtest("groups exist"):
          groups = {g["name"]: g for g in api("/admin/user-groups")["data"]}
          assert {"admins", "family"} <= set(groups), f"groups missing: {list(groups)}"
          assert groups["family"]["friendlyName"] == "Family", groups["family"]

      with subtest("user is in both groups, found by key"):
          family = api(f"/admin/user-groups/{groups['family']['id']}")
          alice = next(u for u in family["users"] if u["username"] == "alice")
          assert alice["email"] == "alice@example.com", alice
          # Users nested in a group come without their own groups, so ask for them
          alice_groups = api(f"/admin/users/{alice['id']}/groups")
          assert sorted(g["name"] for g in alice_groups) == ["admins", "family"], alice_groups

      with subtest("confidential client is limited to its group"):
          web_app = api("/admin/clients/web-app")
          assert web_app["name"] == "Web App", web_app
          assert web_app["callbackURLs"] == ["https://web-app.example.com/auth/callback"], web_app
          assert not web_app["isPublic"], web_app
          assert [g["name"] for g in web_app["allowedUserGroups"]] == ["family"], web_app
          assert [c["id"] for c in family["allowedClients"]] == ["web-app"], family["allowedClients"]

      with subtest("public client exists"):
          assert api("/admin/clients/phone-app")["isPublic"]

      with subtest("client secret from its file works, and a wrong one doesn't"):
          assert token_status("${clientSecret}") == "200", token_status("${clientSecret}")
          assert token_status("wrong-secret-wrong-secret") == "401"

      with subtest("no secrets in the generated config"):
          tfjson = machine.succeed("cat /var/lib/pocket-id/declarative-terraform/main.tf.json")
          for secret in ["${apiKey}", "${clientSecret}"]:
              assert secret not in tfjson, f"{secret} leaked into main.tf.json"

      with subtest("state belongs to pocket-id and nobody else"):
          owner, mode = machine.succeed(
              "stat -c '%U %a' /var/lib/pocket-id/declarative-terraform/terraform.tfstate"
          ).split()
          assert (owner, mode) == ("pocket-id", "600"), (owner, mode)

      with subtest("applying again changes nothing"):
          machine.succeed("systemctl restart declarative-pocket-id.service")
          assert "0 added, 0 changed, 0 destroyed" in last_apply(), last_apply()

      with subtest("removing a client from Nix deletes it"):
          machine.succeed(
              "/run/current-system/specialisation/without-phone-app/bin/switch-to-configuration test"
          )
          machine.wait_for_unit("declarative-pocket-id.service")
          assert "1 destroyed" in last_apply(), last_apply()
          machine.fail(
              "curl -fsS -H 'X-API-Key: ${apiKey}' http://localhost:1411/api/admin/clients/phone-app"
          )
          api("/admin/clients/web-app")
    '';
  };
}
