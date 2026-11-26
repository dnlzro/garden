# Pull-based deploys with comin (https://github.com/nlewo/comin).
#
# A comin-enabled host watches this flake's main branch on GitHub, and builds
# and switches to its own configuration whenever main moves.
#
# To deploy something that isn't on main yet, do it by hand, e.g.:
#
#   nixos-rebuild switch --flake .#<host> --target-host root@<host>.local \
#     --build-host root@<host>.local
#
# comin will preserve this manual deployment; i.e., it will not switch
# automatically until main moves again.
#
# By default, comin pulls every 60 seconds. To build and switch only once each
# night, include core.comin.nightly instead.
#
# On the host, `comin status` shows what's deployed. To view logs:
#
# - `journalctl -u comin` on NixOS
# - `less /var/log/comin.log` on nix-darwin
{
  aspectPath,
  inputs,
  lib,
  ...
}:
let
  # GitHub's SSH host keys; see https://api.github.com/meta
  githubHostKeys = {
    ed25519 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
    ecdsa = "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=";
    rsa = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCj7ndNxQowgcQnjshcLrqPEiiphnt+VTTvDP6mHBL9j1aNUkY4Ue1gvwnGLVlOhGeYrnZaMgRK6+PKCUXaDbC7qtbW8gIkhL7aGCsOr/C56SJMy/BCZfxd1nWzAOxSDPgVsmerOBYfNqltV9/hWCqBywINIR+5dIg6JTJ72pcEpEjcYgXkE2YEFXV1JHnsKgbLWNlhScqb2UmyRkQyytRLtL+38TGxkxCflmO+5Z8CSSNY7GidjMIZ7Q4zMjA2n1nGrlTDkzwDCsw+wqFPGQA179cnfGWOWRVruj16z6XyvxvjJwbz0wQZ75XK5tKSb7FNyeIEs4TT4jk+S4dhPeAUC5y+bDYirYgM4GC7uEnztnZyaVWQ7B381AK4Qdrwt51ZqExKbQpTUNn+EjqoTwvqNj4kqx5QUCI0ThS/YkOxJCXmPUWZbhjpCg56i+2aB6CmK2JGhn57K5mj0MNdBXA4/WnwH6XoPWJzK5Nyu2zB3nAZp+S5hpQs+p1vN1/wsjk=";
  };

  # Fixes for comin on nix-darwin that aren't merged yet (see each file's header
  # for details). Each is skipped once upstream has it. If upstream merges
  # something different instead, the build fails, and the patch should be
  # deleted.
  darwinPatches = [
    ./patches/darwin-activate-user.patch
    ./patches/darwin-system-profile.patch
  ];

  # comin, with whichever of `darwinPatches` upstream doesn't have yet
  patchedComin =
    pkgs:
    inputs.comin.packages.${pkgs.stdenv.hostPlatform.system}.comin.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + lib.concatMapStrings (patch: ''
          if patch -p1 --reverse --dry-run --force --silent < ${patch} >/dev/null; then
            echo "comin: ${baseNameOf patch} is already applied upstream; skipping it"
          else
            patch -p1 --forward < ${patch}
          fi
        '') darwinPatches;
    });
in
{
  flake-file.inputs.comin.url = "github:nlewo/comin";

  den.aspects = lib.setAttrByPath aspectPath {
    os =
      { config, ... }:
      {
        # Must be added to the repo as a (read-only) deploy key; e.g.,
        #
        #   gh repo deploy-key add modules/aspects/core/comin/ssh-key.pub \
        #     --title comin
        age.secrets.comin-ssh-key = {
          rekeyFile = ./ssh-key.age;
          generator.script = "ssh-key";
          settings.comment = "garden-comin";
        };

        programs.ssh.knownHosts = lib.mapAttrs' (
          type: publicKey:
          lib.nameValuePair "github.com-${type}" {
            hostNames = [ "github.com" ];
            inherit publicKey;
          }
        ) githubHostKeys;
      }
      // lib.optionalAttrs (inputs ? comin) {
        services.comin = {
          enable = lib.mkDefault true;
          remotes = [
            {
              name = "origin";
              url = "ssh://git@github.com/dnlzro/garden.git";
              branches.main.name = "main";
              auth = {
                # GitHub only accepts SSH as `git`
                username = "git";
                ssh_deploy_key_path = config.age.secrets.comin-ssh-key.path;
              };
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
        # Who gets notified: the host's only user, else its primary user
        notifyUser = if lib.length userNames == 1 then lib.head userNames else config.system.primaryUser;

        # Shows a macOS notification to `notifyUser` for comin's build and
        # deploy hooks, which run as root, with COMIN_* variables describing
        # what happened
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
          package = patchedComin pkgs;
          # comin defaults to the `users` group, which macOS doesn't have
          grpc.unix_socket_group = "staff";
          postDeploymentCommand = lib.getExe notify;
          postBuildCommand = lib.getExe notify;
        };

        # When a deployment changes comin's own launchd plist (e.g. a new comin,
        # or a nixpkgs bump that rebuilds it), activation unloads comin to
        # reload it. But comin is what's running activation, so by default the
        # activation dies with it, half done, and the new plist never gets
        # loaded, leaving comin stopped. See nlewo/comin#231, which fixes this
        # upstream.
        #
        # Until that PR is merged, two things keep the activation going:
        #
        # 1. AbandonProcessGroup, so launchd kills only comin, not everything
        #    it started.
        # 2. Writing the activation's output to comin's log file, rather than
        #    to the pipe comin reads it from, which breaks once comin is gone.
        #
        # The restarted comin sees the same build as its last deployment, so
        # doesn't run it again; it just stays listed as "running".
        launchd.daemons.comin.serviceConfig = lib.mkIf cfg.enable {
          AbandonProcessGroup = true;
        };
        system.activationScripts.preActivation.text = lib.mkIf cfg.enable ''
          # Only when comin is running this activation (see core.comin)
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
