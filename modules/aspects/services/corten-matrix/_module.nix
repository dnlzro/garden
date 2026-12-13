# The bridge keeps its config and state together in
# $XDG_DATA_HOME/corten-matrix. In that directory, config.yaml links to
# /run/corten-matrix. The bridge logs only to the journal.
#
# With Beeper, run `sudo corten-matrix bbctl login` once. The service then
# registers the bridge with Beeper and saves the config that Beeper returns in
# beeper-config.yaml. Delete that file to register again.
#
# NOTE: This module largely follows the nixpkgs mautrix-* modules
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.corten-matrix;
  format = pkgs.formats.yaml { };

  name = "corten-matrix";
  dataDir = "/var/lib/${name}";
  runtimeDir = "/run/${name}";
  registrationFile = "${dataDir}/registration.yaml";
  synapseUnit = config.services.matrix-synapse.serviceUnit;

  settingsFile = format.generate "${name}-settings.yaml" cfg.settings;
  exe = lib.getExe cfg.package;

  environment = {
    # corten-matrix stores all config, state, and logs in
    # $XDG_DATA_HOME/corten-matrix
    XDG_DATA_HOME = dirOf dataDir;
    XDG_CACHE_HOME = "/var/cache/${name}";
    # bbctl stores its Beeper login in $HOME/.config/bbctl
    HOME = dataDir;
  };

  # Run the bridge's command line as the service's user, with the service's
  # environment. This allows for easy one-time interactive setup (i.e.,
  # bootstrapping with Beeper and Apple logins).
  cli = pkgs.writeShellScriptBin name ''
    [[ $EUID -eq 0 ]] || { echo "${name}: run with sudo" >&2; exit 1; }
    umask 077
    cd ${dataDir}
    exec ${pkgs.util-linux}/bin/runuser -u ${name} -- \
      env ${lib.concatStringsSep " " (lib.mapAttrsToList (k: v: "${k}=${v}") environment)} \
      ${exe} "$@"
  '';

  # Don't start the service until there's a Beeper login
  beeperLoggedIn = pkgs.writeShellScript "${name}-beeper-logged-in" ''
    [[ -f ${dataDir}/beeper-config.yaml ]] || ${exe} bbctl whoami >/dev/null 2>&1 || {
      echo "Not logged in to Beeper: run 'sudo ${name} bbctl login', then restart ${name}" >&2
      exit 1
    }
  '';

  # Merge `settings` onto the bridge's example config, or onto Beeper's config.
  # Keys and tokens that the bridge generates stay the same across restarts.
  prepare = pkgs.writeShellApplication {
    name = "${name}-prepare";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.envsubst
      pkgs.gnugrep
      pkgs.yq
    ];
    # jq programs use their own $variables
    excludeShellChecks = [ "SC2016" ];
    text = ''
      cd ${dataDir}
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT

      link() {
        local target=$1 link=$2
        if [[ -e $link && ! -L $link ]]; then
          echo "moving $link aside to $link.old" >&2
          rm -rf "$link.old"
          mv "$link" "$link.old"
        fi
        ln -sfn "$target" "$link"
      }
      link ${runtimeDir}/config.yaml config.yaml

      ${
        if cfg.environmentFile == null then
          ''cp ${settingsFile} "$tmp/settings.yaml"''
        else
          ''envsubst -i ${settingsFile} -o "$tmp/settings.yaml"''
      }
      ${
        if cfg.beeper.enable then
          ''
            if [[ ! -f beeper-config.yaml ]]; then
              ${exe} bbctl config -o "$tmp/beeper.yaml" ${lib.escapeShellArg cfg.beeper.bridgeName}
              install -m 600 "$tmp/beeper.yaml" beeper-config.yaml
            fi
            yq -y -s '.[0] * .[1]' beeper-config.yaml "$tmp/settings.yaml" >"$tmp/merged.yaml"
          ''
        else
          ''
            ${exe} -c "$tmp/example.yaml" -e >/dev/null
            # Remove example's placeholder entries before merging
            yq -y -s '
              (
                .[0]
                | .bridge.permissions = {}
                | .double_puppet.servers = {}
                | .double_puppet.secrets = {}
              ) * .[1]
            ' "$tmp/example.yaml" "$tmp/settings.yaml" >"$tmp/merged.yaml"
          ''
      }

      cp "$tmp/merged.yaml" "$tmp/generated.yaml"
      if ${lib.boolToString (!cfg.beeper.enable)} || grep -q ': generate$' "$tmp/merged.yaml"; then
        ${exe} -c "$tmp/generated.yaml" -g -r "$tmp/registration.yaml" >/dev/null
      fi

      [[ -f generated-secrets.yaml ]] || echo '{}' >generated-secrets.yaml
      yq -y -s '
        .[0] as $merged | .[1] as $generated | .[2] as $old
        | reduce ($merged | paths(type == "string" and . == "generate")) as $path
            ($old; setpath($path; ($old | getpath($path)) // ($generated | getpath($path))))
      ' "$tmp/merged.yaml" "$tmp/generated.yaml" generated-secrets.yaml >"$tmp/secrets.yaml"
      mv "$tmp/secrets.yaml" generated-secrets.yaml

      yq -y -s '
        .[0] as $merged | .[1] as $secrets
        | reduce ($merged | paths(type == "string" and . == "generate")) as $path
            ($merged; setpath($path; $secrets | getpath($path)))
      ' "$tmp/merged.yaml" generated-secrets.yaml >"$tmp/config.yaml"

      ${lib.optionalString (!cfg.beeper.enable) ''
        old=registration.yaml
        [[ -f $old ]] || old=$tmp/registration.yaml
        yq -y -s '
          .[0] + (.[1] | {as_token, hs_token, sender_localpart})
        ' "$tmp/registration.yaml" "$old" >"$tmp/registration.new.yaml"
        install -m 640 "$tmp/registration.new.yaml" registration.yaml

        yq -y -s '
          .[1] as $registration
          | .[0]
          | .appservice.as_token = $registration.as_token
          | .appservice.hs_token = $registration.hs_token
        ' "$tmp/config.yaml" registration.yaml >"$tmp/config.new.yaml"
        mv "$tmp/config.new.yaml" "$tmp/config.yaml"
      ''}
      ${lib.optionalString (cfg.carddav.file != null) ''
        # The bridge encrypts the password with its own key in carddav.key, so
        # this has to happen on the host
        account=$CREDENTIALS_DIRECTORY/carddav
        mapfile -t flags < <(yq -r '
          to_entries[]
          | select((.key | IN("email", "url", "username", "password")) and (.value // "") != "")
          | "--\(.key)", (.value | tostring)
        ' "$account")
        ${exe} carddav-setup "''${flags[@]}" >"$tmp/carddav.json"
        yq -y -s '
          .[1] as $account | .[2] as $encrypted
          | .[0] | .network.carddav += ($account | del(.password)) + $encrypted
        ' "$tmp/config.yaml" "$account" "$tmp/carddav.json" >"$tmp/config.new.yaml"
        mv "$tmp/config.new.yaml" "$tmp/config.yaml"
      ''}
      install -m 600 "$tmp/config.yaml" ${runtimeDir}/config.yaml
    '';
  };
in
{
  options.services.corten-matrix = {
    enable = lib.mkEnableOption "Corten-Matrix, a Matrix to iMessage puppeting bridge";

    package = lib.mkOption {
      type = lib.types.package;
      description = "The corten-matrix package to use.";
    };

    beeper = {
      enable = lib.mkEnableOption "connecting to Beeper instead of a self-hosted homeserver";
      bridgeName = lib.mkOption {
        type = lib.types.str;
        default = "sh-imessage";
        description = "The bridge's name on Beeper.";
      };
    };

    settings = lib.mkOption {
      inherit (format) type;
      default = { };
      example = lib.literalExpression ''
        {
          homeserver = {
            address = "http://localhost:8008";
            domain = "example.com";
          };
          bridge.permissions."@me:example.com" = "admin";
          network = {
            cloudkit_backfill = true;
            preferred_handle = "tel:+15555550123";
          };
        }
      '';
      description = ''
        The bridge's config.yaml. The service merges it onto the bridge's
        example config, or onto Beeper's config. The options are listed at
        <https://corten-matrix.com/#configuration>.
      '';
    };

    environmentFile = lib.mkOption {
      type = with lib.types; nullOr path;
      default = null;
      description = ''
        A file of environment variables. The service substitutes them for
        `$VARIABLES` in `settings`, which keeps secrets out of the Nix store.
      '';
    };

    carddav.file = lib.mkOption {
      type = with lib.types; nullOr path;
      default = null;
      example = "/run/agenix/carddav";
      description = ''
        A YAML file with an external CardDAV account. The bridge gets contact
        names from this account instead of from iCloud. The file needs `email`
        and `password`, which is an app password. Add `url` and `username` when
        the bridge can't find them from the email alone.
      '';
    };

    registerToSynapse = lib.mkOption {
      type = lib.types.bool;
      default = config.services.matrix-synapse.enable && !cfg.beeper.enable;
      defaultText = lib.literalExpression "config.services.matrix-synapse.enable && !config.services.corten-matrix.beeper.enable";
      description = "Whether to register the bridge's appservice with this host's Synapse.";
    };

    serviceDependencies = lib.mkOption {
      type = with lib.types; listOf str;
      default = [ ];
      example = [ "conduit.service" ];
      description = "Units the bridge starts after, such as a local homeserver other than Synapse.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion =
          cfg.beeper.enable
          || (
            cfg.settings ? homeserver.address
            && cfg.settings ? homeserver.domain
            && cfg.settings ? bridge.permissions
          );
        message = "services.corten-matrix: set settings.homeserver.{address,domain} and settings.bridge.permissions, or beeper.enable.";
      }
    ];

    environment.systemPackages = [ cli ];

    services.corten-matrix.settings = lib.mkMerge [
      {
        # The example config uses PostgreSQL, which upstream doesn't support
        database = {
          type = lib.mkDefault "sqlite3-fk-wal";
          uri = lib.mkDefault "file:${dataDir}/corten-matrix.db?_txlock=immediate";
        };

        # Write to the journal without colours (journalctl hides lines with
        # colour codes as blob data)
        logging.writers = lib.mkDefault [
          {
            type = "stdout";
            format = "pretty";
          }
        ];
      }

      # `corten-matrix setup-beeper` sets these to backfill all history in large
      # batches
      (lib.mkIf cfg.beeper.enable {
        backfill = {
          max_initial_messages = lib.mkDefault 2147483647;
          max_catchup_messages = lib.mkDefault 5000;
          queue = {
            batch_size = lib.mkDefault 10000;
            batch_delay = lib.mkDefault 1;
            max_batches = lib.mkDefault (-1);
          };
        };
      })
    ];

    users.users.${name} = {
      isSystemUser = true;
      group = name;
      home = dataDir;
      description = "Corten-Matrix bridge user";
    };
    users.groups.${name} = { };

    services.matrix-synapse = lib.mkIf cfg.registerToSynapse {
      settings.app_service_config_files = [ registrationFile ];
    };
    systemd.services.matrix-synapse = lib.mkIf cfg.registerToSynapse {
      serviceConfig.SupplementaryGroups = [ name ];
    };

    systemd.services.${name} = {
      description = "Corten-Matrix, a Matrix to iMessage puppeting bridge";
      wantedBy = [ "multi-user.target" ];
      wants = [
        "network-online.target"
      ]
      ++ cfg.serviceDependencies
      ++ lib.optional cfg.registerToSynapse synapseUnit;
      after = [ "network-online.target" ] ++ cfg.serviceDependencies;
      # Synapse reads registration.yaml when it starts and exits if the file is
      # missing. This service's ExecStartPre writes that file, so it has to
      # start _before_ Synapse, not after. The bridge keeps retrying until
      # Synapse is up.
      before = lib.optional cfg.registerToSynapse synapseUnit;

      path = lib.optional (cfg.settings.network.video_transcoding or false) pkgs.ffmpeg-headless;

      inherit environment;

      serviceConfig = {
        User = name;
        Group = name;
        EnvironmentFile = lib.mkIf (cfg.environmentFile != null) cfg.environmentFile;
        LoadCredential = lib.mkIf (cfg.carddav.file != null) "carddav:${cfg.carddav.file}";

        ExecCondition = lib.mkIf cfg.beeper.enable beeperLoggedIn;
        ExecStartPre = lib.getExe prepare;
        # Without `-n`, the bridge replaces the config.yaml symlink with a copy
        ExecStart = "${exe} -c ${dataDir}/config.yaml -n";
        WorkingDirectory = dataDir;
        Restart = "on-failure";
        RestartSec = 5;
        LimitNOFILE = 65536;

        StateDirectory = name;
        # Synapse joins the corten-matrix group through its SupplementaryGroups
        # above. That group needs read access here to reach registration.yaml.
        StateDirectoryMode = "0750";
        RuntimeDirectory = name;
        RuntimeDirectoryMode = "0700";
        CacheDirectory = name;
        CacheDirectoryMode = "0700";
        UMask = "0077";

        LockPersonality = true;
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        PrivateUsers = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectHome = true;
        ProtectHostname = true;
        ProtectKernelLogs = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectProc = "invisible";
        ProtectSystem = "strict";
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_NETLINK"
          "AF_UNIX"
        ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
        SystemCallFilter = [ "@system-service" ];
      };
    };
  };
}
