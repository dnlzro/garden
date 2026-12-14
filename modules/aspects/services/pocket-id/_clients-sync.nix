# Reconciles Pocket ID's clients with services.pocket-id.clients (see
# ./_clients.nix). A service writes them out as OpenTofu config, then applies it
# with Pocket ID's own provider.
{
  config,
  lib,
  pkgs,
  self',
  ...
}:
let
  cfg = config.services.pocket-id;
  apiKeyPath = config.age.secrets.pocket-id-static-api-key.path;
  localURL = "http://${cfg.settings.HOST}:${toString cfg.settings.PORT}";

  provider = self'.packages.terraform-provider-pocketid;
  tofu = pkgs.opentofu.withPlugins (_: [ provider ]);

  tofuConfig = (pkgs.formats.json { }).generate "main.tf.json" (
    {
      terraform = {
        required_providers.pocketid = {
          source = "pocket-id/pocketid";
          inherit (provider) version;
        };
        backend.local.path = "/var/lib/pocket-id-clients/terraform.tfstate";
      };
      variable.credentials_dir.type = "string";
      provider.pocketid.base_url = localURL;
    }
    # OpenTofu rejects an empty resource block
    // lib.optionalAttrs (cfg.clients != { }) {
      resource = {
        pocketid_client = lib.mapAttrs (
          name: client:
          {
            client_id = client.id;
            inherit (client) name;
            callback_urls = client.callbackURLs;
            is_public = client.public;
            pkce_enabled = client.pkce;
          }
          // lib.optionalAttrs (client.secretFile != null) {
            client_secret = "\${sensitive(trimspace(file(\"\${var.credentials_dir}/client-${name}\")))}";
          }
        ) cfg.clients;
      };
    }
  );
in
lib.mkIf cfg.enable {
  services.pocket-id.credentials.STATIC_API_KEY = apiKeyPath;

  age.secrets.pocket-id-static-api-key = {
    rekeyFile = ./static-api-key.age;
    generator.script = "hex";
  };

  systemd.services.pocket-id-clients = {
    description = "Sync Pocket ID's clients with Nix";
    after = [ "pocket-id.service" ];
    requires = [ "pocket-id.service" ];
    wantedBy = [ "multi-user.target" ];
    path = [
      tofu
      pkgs.curl
    ];
    environment = {
      TF_IN_AUTOMATION = "1";
      TF_INPUT = "0";
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      DynamicUser = true;
      PrivateTmp = true;
      # Holds the state, which includes client secrets
      StateDirectory = "pocket-id-clients";
      StateDirectoryMode = "0700";
      LoadCredential = [
        "api-key:${apiKeyPath}"
      ]
      ++ lib.mapAttrsToList (name: client: "client-${name}:${client.secretFile}") (
        lib.filterAttrs (_: client: client.secretFile != null) cfg.clients
      );
      # Leaves time for Pocket ID to upgrade its database
      TimeoutStartSec = "15min";
    };
    script = ''
      POCKETID_API_TOKEN=$(<"$CREDENTIALS_DIRECTORY/api-key")
      export POCKETID_API_TOKEN
      export TF_VAR_credentials_dir=$CREDENTIALS_DIRECTORY

      until curl -fsS -o /dev/null ${localURL}/healthz; do
        sleep 2
      done

      # Starts afresh each time, keeping only the state
      HOME=$(mktemp -d)
      export HOME
      cd "$HOME"
      ln -s ${tofuConfig} main.tf.json
      tofu init
      tofu apply -auto-approve
    '';
  };
}
