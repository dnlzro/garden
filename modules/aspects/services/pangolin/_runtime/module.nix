# Adds services.pangolin.runtime, for declaring Pangolin's organization, sites,
# resources, targets, rules, private resources and machine clients in Nix.
#
# Once Pangolin is running, a systemd service (declarative-pangolin) uses
# OpenTofu to make Pangolin match.
#
# Based on declarative-runtime's lldap setup; see:
# https://github.com/applicative-systems/declarative-runtime/blob/9b4b91bbf468115feb9685b9ba53808da1e5d019/services/lldap/module.nix
sources:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  pangolin = config.services.pangolin;
  cfg = pangolin.runtime;
  tflib = import ./lib.nix (sources // { inherit pkgs; });
  tf = tflib.pangolinTfConfig cfg;
  # NOTE: This URL answers even without an API key, so it works before anything
  # is set up
  healthUrl = "${cfg.baseUrl}/v1/";
in
{
  options.services.pangolin.runtime = {
    enable = mkEnableOption "declarative Pangolin organization, sites, resources, targets, rules, private resources, and machine clients, applied with OpenTofu";

    baseUrl = mkOption {
      type = types.str;
      default = "http://127.0.0.1:${toString (pangolin.settings.server.integration_port or 3003)}";
      defaultText = literalExpression ''"http://127.0.0.1:''${toString (config.services.pangolin.settings.server.integration_port or 3003)}"'';
      description = ''
        URL the provider reaches Pangolin's integration API at, without /v1.
        The API needs settings.flags.enable_integration_api.
      '';
    };

    tokenFile = mkOption {
      type = types.str;
      description = ''
        Path to a Pangolin API key (<ID>.<secret>) that can use every action
        in `org`. Specify on its own, or as PANGOLIN_ROOT_API_KEY in an
        environment file.

        Sites' newt_secretFile works the same way with NEWT_SECRET, so it can
        be Newt's environment file. So does clients' secretFile, with
        PANGOLIN_CLIENT_SECRET, so it can be the CLI's environment file.
      '';
    };

    org = mkOption {
      type = types.submodule { options = tflib.resourceTypes.org.attrs; };
      description = ''
        The organization everything goes in. Created if it doesn't exist
        already.

        Pangolin makes the server admin its owner, so the admin account has
        to exist first (see adminCredentialsFile); until then, applying
        fails.

        NOTE: OpenTofu will refuse to delete or replace an existing org (e.g.,
        if you change org_id, subnet, or utility_subnet).

        Provider documentation: <https://search.opentofu.org/provider/stackopshq/pangolin/v${sources.provider.version}/docs/resources/org>.
      '';
    };

    adminCredentialsFile = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = ''
        Path to an environment file with PANGOLIN_ADMIN_EMAIL and
        PANGOLIN_ADMIN_PASSWORD, for Pangolin's server admin. Before applying
        the Terraform config, the admin is made with (or changed to match)
        these details.

        Must have an uppercase and a lowercase letter, a digit, and a special
        character.

        NOTE: Behind the scenes, pangctl takes the password as an argument, so
        other users on the host can see it in the process list while it runs.

        If null, you must make the admin yourself (in the dashboard), with the
        setup token from Pangolin's log.
      '';
    };

    grantTokenActions = mkOption {
      type = types.bool;
      default = false;
      description = ''
         Whether to grant the key in `tokenFile` every action before applying.

        NOTE: The root key from PANGOLIN_ROOT_API_KEY is created by Pangolin with
        with no actions, and only a key that already has them can grant actions
        through the API. This option overcomes that limitation by writing
        directly to Pangolin's database. See:
        https://github.com/fosrl/pangolin/issues/4341
      '';
    };
  }
  # Except org, which is the single one above rather than an attribute set
  // removeAttrs tflib.resourceOptions [ "org" ];

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = pangolin.enable;
        message = "services.pangolin.runtime requires services.pangolin.enable = true.";
      }
      {
        assertion = pangolin.settings.flags.enable_integration_api or false;
        message = "services.pangolin.runtime requires services.pangolin.settings.flags.enable_integration_api = true.";
      }
    ];

    systemd.services.declarative-pangolin = lib.mkMerge [
      (tflib.mkReconcileService {
        name = "declarative-pangolin";
        tfConfig = tf.config;
        inherit (tf) credentials;
        afterUnits = [ "pangolin.service" ];
        inherit healthUrl;
        inherit (cfg) tokenFile;
        user = "pangolin";
        group = "fossorial";
        stateDir = pangolin.dataDir;
      })

      {
        # The provider checks that the org exists as soon as it starts, and
        # stops if it doesn't. Skip that, so OpenTofu can make the org.
        environment.PANGOLIN_SKIP_HEALTH_PROBE = "1";

        # If applying fails, try again a few times. Some failures fix themselves
        # on the next try. e.g., when a site has to be replaced, Pangolin
        # deletes its targets along with it, so OpenTofu's update of those
        # targets fails; the next try creates them again.
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = "15s";
        };
        startLimitBurst = 4;
        startLimitIntervalSec = 600;
      }

      (mkIf (cfg.adminCredentialsFile != null) {
        serviceConfig.LoadCredential = [
          "pangolin_admin:${cfg.adminCredentialsFile}"
        ]
        ++ lib.optional (pangolin.environmentFile != null) "pangolin_env:${pangolin.environmentFile}";
        path = [
          pkgs.curl
          pkgs.gnused
        ];
        # Makes or updates the server admin (see adminCredentialsFile)
        preStart = ''
          admin=$CREDENTIALS_DIRECTORY/pangolin_admin
          email=$(sed -n 's/^PANGOLIN_ADMIN_EMAIL=//p' "$admin")
          password=$(sed -n 's/^PANGOLIN_ADMIN_PASSWORD=//p' "$admin")
          if [[ -z $email || -z $password ]]; then
            echo "adminCredentialsFile needs PANGOLIN_ADMIN_EMAIL and PANGOLIN_ADMIN_PASSWORD" >&2
            exit 1
          fi

          # Wait for Pangolin to answer, by which time it's set up its
          # database
          curl --fail --silent --show-error --output /dev/null \
            --retry 60 --retry-connrefused --retry-delay 2 ${healthUrl}

          (
            # pangctl reads Pangolin's config from config/config.yml, and
            # needs the same environment as Pangolin (SERVER_SECRET, at
            # least). Each line is NAME=value, as in systemd's
            # EnvironmentFile.
            cd ${pangolin.dataDir}
            ${lib.optionalString (pangolin.environmentFile != null) ''
              while IFS= read -r line; do
                if [[ $line =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
                  export "''${BASH_REMATCH[1]}=''${BASH_REMATCH[2]}"
                fi
              done < "$CREDENTIALS_DIRECTORY/pangolin_env"
            ''}
            ${lib.getExe' pangolin.package "pangctl"} set-admin-credentials \
              --email "$email" --password "$password"
          )
        '';
      })

      {
        path = [
          pkgs.curl
          pkgs.gnused
          pkgs.jq
        ];
        # If Pangolin already has the org but OpenTofu doesn't, import it
        # instead of creating it. Runs last, so the key will already have
        # actions granted to it.
        preStart = lib.mkAfter ''
          workDir=${pangolin.dataDir}/declarative-terraform
          mkdir -p "$workDir"
          rm -f "$workDir/import.tf.json"

          # Forget the provider that tofu init installed last time, so it
          # installs the one Nix gives it now. Otherwise it keeps the old one
          # whenever the version number is the same, e.g. after a change to
          # one of the provider's patches. The lock file only records that
          # old provider's checksum.
          #
          # TODO: Remove when
          # https://github.com/applicative-systems/declarative-runtime/issues/18
          # is resolved
          rm -rf "$workDir/.terraform/providers" "$workDir/.terraform.lock.hcl"

          state=$workDir/terraform.tfstate
          if ! { [[ -f $state ]] && jq -e \
            'any(.resources[]?; .type == "pangolin_org" and .name == "${tflib.orgLabel}")' \
            "$state" >/dev/null; }; then
            keyFile=$CREDENTIALS_DIRECTORY/${tflib.tokenVar}
            key=$(sed -n 's/^PANGOLIN_ROOT_API_KEY=//p' "$keyFile")
            if [[ -z $key ]]; then
              key=$(<"$keyFile")
            fi

            curl --fail --silent --show-error --output /dev/null \
              --retry 60 --retry-connrefused --retry-delay 2 ${healthUrl}

            status=$(curl --silent --output /dev/null --write-out '%{http_code}' \
              --header "Authorization: Bearer $key" \
              ${cfg.baseUrl}/v1/org/${cfg.org.org_id})
            if [[ $status == 200 ]]; then
              echo "Org ${cfg.org.org_id} already exists in Pangolin; importing it"
              jq -n '{import: [{to: "pangolin_org.${tflib.orgLabel}", id: "${cfg.org.org_id}"}]}' \
                > "$workDir/import.tf.json"
            fi
          fi
        '';
      }

      (mkIf cfg.grantTokenActions {
        path = [
          pkgs.gnused
          pkgs.sqlite
        ];
        # Gives the API key permission to do everything, by writing to
        # Pangolin's database directly (see grantTokenActions).
        #
        # NOTE: This runs as Pangolin's own user. SQLite can create extra
        # files next to the database, and if root made them, Pangolin
        # couldn't open them.
        preStart = ''
          key=$CREDENTIALS_DIRECTORY/${tflib.tokenVar}
          # Get the key's ID (the part before the dot). The file either has
          # a PANGOLIN_ROOT_API_KEY=... line or is just the key (see tokenFile).
          id=$(sed -n 's/^PANGOLIN_ROOT_API_KEY=//p' "$key" | cut -d . -f 1)
          if [[ -z $id ]]; then
            id=$(cut -d . -f 1 "$key")
          fi
          if [[ ! $id =~ ^[a-z0-9]{15}$ ]]; then
            echo "The API key's ID should be 15 lowercase letters and digits" >&2
            exit 1
          fi

          # Wait for Pangolin to answer. It adds the key to its database
          # while starting up, before it starts answering, so the key will be
          # there by then.
          curl --fail --silent --show-error --output /dev/null \
            --retry 60 --retry-connrefused --retry-delay 2 ${healthUrl}

          sqlite3 -cmd '.timeout 10000' ${pangolin.dataDir}/config/db/db.sqlite "
            INSERT INTO apiKeyActions (apiKeyId, actionId)
            SELECT '$id', actionId FROM actions
            WHERE actionId NOT IN (
              SELECT actionId FROM apiKeyActions WHERE apiKeyId = '$id'
            )"
        '';
      })
    ];
  };
}
