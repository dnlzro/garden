{
  aspectPath,
  garden,
  lib,
  rootPath,
  ...
}:
let
  description = ''
    Pangolin's CLI (https://docs.pangolin.net/manage/clients/platforms/cli),
    connected as a machine client, so this host can reach private services
    (see pangolin-resources) without anyone signing in.

    Pangolin's host creates the client in Pangolin, with the ID and secret
    from here (see pangolin-clients). The client runs as a launchd daemon,
    labelled like the one `pangolin service install client` would make, so
    these work:

      sudo pangolin service status client
      sudo pangolin service logs client

    SSH reaches other hosts through Pangolin by their bare name (`ssh aloe`),
    when they run Newt (see pangolin-resources). SSH tries the host's alias
    (aloe.internal) first, which the client resolves, and falls back to the
    bare name if the alias doesn't resolve.

    To set up a new host, from the devshell, run `agenix generate`, then
    `agenix rekey`. The client keeps trying to connect until Pangolin's host
    has been deployed with it.

    Currently nix-darwin only.
  '';

  # Same as `pangolin service install client`, so its status and logs commands
  # find this daemon
  label = "net.pangolin.client";
  logFile = "/var/log/pangolin/pangolin-client.log";

  hostsWithKeys = lib.filter (host: builtins.pathExists host.keys.ssh.pub) garden.hosts;

  hostAspect =
    { host, ... }:
    let
      envFile = rootPath + "/modules/hosts/${host.name}/pangolin-cli-env.age";
      olmId = builtins.substring 0 15 (builtins.hashString "sha256" "pangolin-cli-${host.name}");
    in
    {
      name = "services/pangolin-cli/${host.name}";

      pangolin-clients = {
        inherit (host) name;
        inherit olmId;
        secretRekeyFile = envFile;
      };

      darwin =
        { config, pkgs, ... }:
        let
          secret = config.age.secrets.pangolin-cli-env.path;
        in
        {
          environment.systemPackages = [ pkgs.pangolin-cli ];

          # `ssh aloe` looks for aloe.internal first (see
          # garden.lib.pangolin.hostAlias). Only for the fleet's bare names,
          # so other names never wait on an extra lookup.
          programs.ssh.extraConfig = ''
            Host ${lib.concatMapStringsSep " " (host: host.hostName) garden.hosts}
              CanonicalizeHostname yes
              CanonicalDomains ${garden.lib.pangolin.hostDomain}
              CanonicalizeMaxDots 0
          '';

          # SSH checks the host's key under the name it ends up using
          programs.ssh.knownHosts = lib.listToAttrs (
            map (
              host: lib.nameValuePair host.name { hostNames = [ (garden.lib.pangolin.hostAlias host) ]; }
            ) hostsWithKeys
          );

          launchd.daemons.pangolin-client = {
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
              EnvironmentVariables = {
                PANGOLIN_CLIENT_ID = olmId;
                PANGOLIN_ENDPOINT = "https://${garden.domains.anonymous.pangolin}";
              };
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

          age.secrets.pangolin-cli-env = {
            rekeyFile = envFile;
            generator.script =
              { pkgs, ... }:
              ''
                echo "PANGOLIN_CLIENT_SECRET=$(${lib.getExe pkgs.openssl} rand -hex 24)"
              '';
          };
        };
    };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;
    includes = [ hostAspect ];

    nixos.assertions = [
      {
        assertion = false;
        message = "services.pangolin-cli only supports nix-darwin so far.";
      }
    ];
  };
}
