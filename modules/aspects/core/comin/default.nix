{
  aspectPath,
  inputs,
  lib,
  ...
}:
let
  description = ''
    Pull-based deploys with comin (https://github.com/nlewo/comin).

    A comin-enabled host watches the main branch of this flake's repo, and
    builds and switches to its own configuration whenever main moves. Each host
    that includes this aspect sets the repo's URL in its `core.comin.url`
    setting. For a public repo, use its HTTPS URL, so comin needs no key.

    To deploy something that isn't on main yet, do it by hand, e.g.:

      nixos-rebuild switch --flake .#<host> --target-host root@<host>.local \
        --build-host root@<host>.local

    comin keeps that deployment: it doesn't switch again until main moves.

    By default, comin pulls every 60 seconds. To build and switch only once each
    night, include core.comin.nightly instead.

    On the host, `comin status` shows what's deployed. To view logs:

    - `journalctl -u comin` on NixOS
    - `less /var/log/comin.log` on nix-darwin
  '';
in
{
  flake-file.inputs.comin.url = "github:nlewo/comin";

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    settings.url = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "https://github.com/me/nix-config.git";
      description = ''
        URL of the Git repo that comin pulls this flake from. Required on every
        host that includes `core.comin`.
      '';
    };

    os =
      { host, ... }:
      let
        inherit (lib.getAttrFromPath aspectPath host.settings) url;
      in
      lib.optionalAttrs (inputs ? comin) {
        services.comin = {
          enable = lib.mkDefault true;
          remotes = [
            {
              name = "origin";
              url =
                if url != null then
                  url
                else
                  throw "core.comin: host ${host.name} includes core.comin, but doesn't set its repo's URL. Set `den.hosts.${host.system}.${host.name}.settings.core.comin.url`.";
              branches.main.name = "main";
            }
          ];
        };
      };

    nixos.imports = lib.optional (inputs ? comin) inputs.comin.nixosModules.comin;

    darwin =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        cfg = config.services.comin;
        userNames = lib.attrNames host.users;
        notifyUser = if lib.length userNames == 1 then lib.head userNames else config.system.primaryUser;

        # comin runs its build and deploy hooks as root, with `COMIN_*`
        # variables describing what happened, so this shows the notification
        # as `notifyUser`.
        notify = pkgs.writeShellApplication {
          name = "comin-notify";
          text = ''
            sha=''${COMIN_GIT_SHA:-}
            sha=''${sha:0:12}
            subject=''${COMIN_GIT_MSG:-}
            subject=''${subject%%$'\n'*}
            case "''${COMIN_PHASE:-}/''${COMIN_STATUS:-}" in
              deploy/done) message="Deployed $sha: $subject" ;;
              deploy/failed) message="Deploying $sha failed: ''${COMIN_ERROR_MSG:-unknown error}" ;;
              build/failed) message="Building $sha failed: ''${COMIN_ERROR_MSG:-unknown error}" ;;
              nightly/failed) message="Nightly deploy failed: ''${COMIN_ERROR_MSG:-unknown error}" ;;
              *) exit 0 ;;
            esac

            uid=$(/usr/bin/id -u ${lib.escapeShellArg notifyUser})
            /bin/launchctl asuser "$uid" /usr/bin/sudo --user=${lib.escapeShellArg notifyUser} -- \
              /usr/bin/osascript \
              -e 'on run argv' \
              -e 'display notification (item 2 of argv) with title (item 1 of argv)' \
              -e 'end run' \
              "comin" "$message" >/dev/null 2>&1 || true
          '';
        };
      in
      {
        imports = lib.optional (inputs ? comin) inputs.comin.darwinModules.comin;
      }
      // lib.optionalAttrs (inputs ? comin) {
        services.comin = {
          # comin defaults to the `users` group, which macOS doesn't have
          grpc.unix_socket_group = "staff";
          postDeploymentCommand = lib.getExe notify;
          postBuildCommand = lib.getExe notify;
        };

        # When a deployment changes comin's own launchd plist (e.g., a new
        # comin, or a nixpkgs bump that rebuilds it), activation unloads comin
        # to reload it. But comin is running the activation, so by default the
        # activation dies with it, half done, and the new plist never gets
        # loaded, leaving comin stopped.
        #
        # Until nlewo/comin#231 fixes this upstream, two things keep the
        # activation going:
        #
        # 1. `AbandonProcessGroup`, so launchd kills only comin, not everything
        #    it started.
        # 2. Writing the activation's output to comin's log file, rather than
        #    to the pipe comin reads it from, which breaks once comin is gone.
        #
        # The restarted comin sees the same build as its last deployment, so it
        # doesn't run it again; it just stays listed as "running".
        launchd.daemons.comin.serviceConfig = lib.mkIf cfg.enable {
          AbandonProcessGroup = true;
        };
        system.activationScripts.preActivation.text = lib.mkIf cfg.enable ''
          cominPid=$({ /bin/launchctl list com.github.nlewo.comin 2>/dev/null || true; } |
            sed -n 's/^[[:space:]]*"PID" = \([0-9]*\);$/\1/p')
          if [[ -n "$cominPid" && "$PPID" == "$cominPid" ]]; then
            echo "activation output continues in /var/log/comin.log" >&2
            exec >>/var/log/comin.log 2>&1
          fi
        '';
      };
  };
}
