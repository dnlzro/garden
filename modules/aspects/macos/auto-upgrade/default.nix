# Nightly unattended upgrade: pull the flake's main branch (kept current by
# the `update` CI job, see modules/meta/ci), rebase local work onto it, build,
# and switch. Anything unexpected (rebase conflicts, a failed build) restores
# the repo to how it was and leaves the running system alone.
#
# Logs go to /var/log/garden-auto-upgrade.log. To run it now:
#
#   sudo launchctl kickstart -p system/org.nixos.garden-auto-upgrade
{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    darwin =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        cfg = config.garden.auto-upgrade;
        userNames = lib.attrNames host.users;
        hmUser = config.home-manager.users.${cfg.user} or { };
        # The same jj the user runs, so both agree on the repo format
        jujutsu =
          if hmUser.programs.jujutsu.enable or false then hmUser.programs.jujutsu.package else pkgs.jujutsu;

        upgrade = pkgs.writeShellApplication {
          name = "garden-auto-upgrade";
          runtimeInputs = [
            config.nix.package
            pkgs.git
            jujutsu
          ];
          runtimeEnv = {
            USER_NAME = cfg.user;
            FLAKE_DIR = cfg.flakeDirectory;
            FLAKE_ATTR = "darwinConfigurations.${host.name}.config.system.build.toplevel";
            TARGET = "${cfg.branch}@${cfg.remote}";
            REMOTE = cfg.remote;
            BRANCH = cfg.branch;
            MIN_BATTERY = toString cfg.minBattery;
          };
          text = builtins.readFile ./upgrade.bash;
        };
      in
      {
        options.garden.auto-upgrade = {
          user = lib.mkOption {
            type = lib.types.str;
            default =
              if lib.length userNames == 1 then lib.head userNames else config.system.primaryUser or null;
            defaultText = lib.literalMD "the host's only user, else `system.primaryUser`";
            description = "User who owns the flake checkout; repo and build steps run as them.";
          };
          flakeDirectory = lib.mkOption {
            type = lib.types.str;
            default = hmUser.home.flakeDirectory;
            defaultText = lib.literalExpression "config.home-manager.users.\${user}.home.flakeDirectory";
            description = "The user's jj checkout of this flake.";
          };
          remote = lib.mkOption {
            type = lib.types.str;
            default = "origin";
          };
          branch = lib.mkOption {
            type = lib.types.str;
            default = "main";
          };
          time = {
            hour = lib.mkOption {
              type = lib.types.ints.between 0 23;
              default = 3;
            };
            minute = lib.mkOption {
              type = lib.types.ints.between 0 59;
              default = 30;
            };
          };
          wake = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = ''
              Schedule a daily wake (`pmset repeat`) a few minutes before the
              upgrade, so it runs on time rather than at the next wake. Note
              this replaces any other `pmset repeat` schedule; when turning it
              off, clear it with `sudo pmset repeat cancel`.
            '';
          };
          minBattery = lib.mkOption {
            type = lib.types.ints.between 0 100;
            default = 50;
            description = "On battery power, skip the upgrade below this charge (%).";
          };
        };

        config = {
          environment.systemPackages = [ upgrade ];

          launchd.daemons.garden-auto-upgrade.serviceConfig = {
            # Run it through the current system's profile, so the plist doesn't
            # change when the script does. Activation reloads daemons whose
            # plist changed, which would kill this one mid-switch.
            ProgramArguments = [ "/run/current-system/sw/bin/garden-auto-upgrade" ];
            StartCalendarInterval = [
              {
                Hour = cfg.time.hour;
                Minute = cfg.time.minute;
              }
            ];
            StandardOutPath = "/var/log/garden-auto-upgrade.log";
            StandardErrorPath = "/var/log/garden-auto-upgrade.log";
            # Belt and braces for the above: let activation outlive the job
            AbandonProcessGroup = true;
            ExitTimeOut = 1800;
            Nice = 10;
          };

          system.activationScripts.postActivation.text = lib.mkIf cfg.wake (
            let
              # Five minutes early, wrapping around midnight
              total = lib.mod (cfg.time.hour * 60 + cfg.time.minute - 5 + 1440) 1440;
              pad = n: lib.fixedWidthNumber 2 n;
            in
            ''
              pmset repeat wakeorpoweron MTWRFSU ${pad (total / 60)}:${pad (lib.mod total 60)}:00
            ''
          );

          environment.etc."newsyslog.d/garden-auto-upgrade.conf".text = ''
            # logfilename                      [owner:group] mode count size when flags
            /var/log/garden-auto-upgrade.log                 644  7     1024 *    J
          '';
        };
      };
  };
}
