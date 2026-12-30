{
  den,
  garden,
  lib,
  ...
}:
let
  description = ''
    Pangolin's CLI (https://docs.pangolin.net/manage/clients/platforms/cli),
    connected as a machine client, so this host can reach private services
    (see pangolin-resources) without anyone signing in.

    Pangolin's host creates the client in Pangolin, with the ID and secret
    from here (see pangolin-clients). The client runs as a launchd daemon or
    systemd service, named like the one `pangolin service install client`
    would make, so these work:

      sudo pangolin service status client
      sudo pangolin service logs client

    SSH reaches other hosts through Pangolin by their bare name (`ssh aloe`),
    when they run Newt (see pangolin-resources). SSH tries the host's alias
    (aloe.internal) first, which the client resolves, and falls back to the
    bare name if the alias doesn't resolve.

    To set up a new host, from the devshell, run `agenix generate`, then
    `agenix rekey`. The client keeps trying to connect until Pangolin's host
    has been deployed with it.
  '';

  # Same as `pangolin service install client`, so its status and logs commands
  # find this daemon
  label = "net.pangolin.client";
  logFile = "/var/log/pangolin/pangolin-client.log";

  hostAspect =
    { host, ... }:
    let
      envFile = host.secrets.file "pangolin-cli-env";
      olmId = builtins.substring 0 15 (builtins.hashString "sha256" "pangolin-cli-${host.name}");
      environment = {
        PANGOLIN_CLIENT_ID = olmId;
        PANGOLIN_ENDPOINT = "https://${garden.domains.anonymous.pangolin}";
      };
    in
    {
      name = "services/pangolin-cli/${host.name}";

      pangolin-clients = {
        inherit (host) name;
        inherit olmId;
        secretRekeyFile = envFile;
      };

      os =
        {
          pkgs,
          ssh-host-keys,
          ...
        }:
        let
          hostKeys = garden.lib.ssh.sortHostKeys ssh-host-keys;
        in
        {
          environment.systemPackages = [ pkgs.pangolin-cli ];

          # `ssh aloe` looks for aloe.internal first (see
          # garden.lib.pangolin.hostAlias). Only for the fleet's bare names,
          # so other names never wait on an extra lookup.
          programs.ssh.extraConfig = ''
            Host ${lib.concatMapStringsSep " " (key: key.hostName) hostKeys}
              CanonicalizeHostname yes
              CanonicalDomains ${garden.lib.pangolin.hostDomain}
              CanonicalizeMaxDots 0
          '';

          # SSH checks the host's key under the name it ends up using
          programs.ssh.knownHosts = lib.listToAttrs (
            map (key: lib.nameValuePair key.name { hostNames = [ (garden.lib.pangolin.hostAlias key) ]; }) (
              garden.lib.ssh.generated hostKeys
            )
          );

          age.secrets.pangolin-cli-env = {
            rekeyFile = envFile;
            generator.script =
              { pkgs, ... }:
              ''
                echo "PANGOLIN_CLIENT_SECRET=$(${lib.getExe pkgs.openssl} rand -hex 24)"
              '';
          };
        };

      darwin =
        { config, pkgs, ... }:
        let
          secret = config.age.secrets.pangolin-cli-env.path;
        in
        {
          # Its endpoint is Pleasance's domain (see
          # /docs/inputs-chicken-or-the-egg.md)
          launchd.daemons.pangolin-client = lib.mkIf garden.optionalInputs.pleasance.available {
            # launchd can't read an environment file, so take the secret out
            # of it here. At boot, launchd can start this before agenix has
            # decrypted the file.
            script = ''
              /bin/wait4path ${secret}
              PANGOLIN_CLIENT_SECRET=$(/usr/bin/sed -n 's/^PANGOLIN_CLIENT_SECRET=//p' ${secret})
              export PANGOLIN_CLIENT_SECRET
              exec ${lib.getExe pkgs.pangolin-cli} up client --attach
            '';
            serviceConfig = {
              Label = label;
              EnvironmentVariables = environment;
              RunAtLoad = true;
              KeepAlive = true;
              StandardOutPath = logFile;
              StandardErrorPath = logFile;
            };
          };

          # launchd doesn't create the log's folder. nix-darwin loads launchd
          # daemons after preActivation and before postActivation.
          system.activationScripts.preActivation.text = ''
            mkdir -p ${dirOf logFile}
          '';
        };

      nixos =
        { config, pkgs, ... }:
        {
          # Only with Pleasance, like the launchd daemon. Same unit as
          # `pangolin service install client` would make.
          systemd.services.pangolin-client = lib.mkIf garden.optionalInputs.pleasance.available {
            description = "Pangolin client";
            wants = [ "network-online.target" ];
            after = [ "network-online.target" ];
            wantedBy = [ "multi-user.target" ];
            inherit environment;
            # The client points the system's DNS at itself with resolvconf.
            # Without it, it would overwrite /etc/resolv.conf directly.
            path = lib.optional config.networking.resolvconf.enable config.networking.resolvconf.package;
            # Never give up, since Pangolin's host might not know this client yet
            startLimitIntervalSec = 0;
            serviceConfig = {
              ExecStart = "${lib.getExe pkgs.pangolin-cli} up client --attach";
              EnvironmentFile = config.age.secrets.pangolin-cli-env.path;
              Restart = "always";
              RestartSec = 5;
              UMask = "0077";
              PrivateTmp = true;
            };
          };
        };
    };
in
{
  garden.optionalInputs.pleasance.leavesOut = [ "Pangolin's CLI client" ];

  den.aspects.services.pangolin-cli = {
    inherit description;
    includes = [
      hostAspect
      # Every host's key and name, from secrets.ssh-keys.hosts
      den.aspects.secrets.ssh-keys.fleet
    ];
  };
}
