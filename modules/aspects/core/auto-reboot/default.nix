{
  den,
  garden,
  lib,
  ...
}:
let
  waitMinutes = 20;
  healthMinutes = 5;
  tries = 2;

  cominBlocker =
    pkgs: comin:
    pkgs.writeShellApplication {
      name = "comin-blocker";
      runtimeInputs = [
        comin
        pkgs.jq
      ];
      text = builtins.readFile ./comin-blocker.bash;
    };

  # Newt's host is reached through Pangolin's, so only reboot one at a time
  pangolinBlocker =
    pkgs: endpoint:
    pkgs.writeShellApplication {
      name = "pangolin-blocker";
      runtimeInputs = [ pkgs.curl ];
      runtimeEnv.ENDPOINT = endpoint;
      text = ''
        if ! curl --silent --fail --location --max-time 15 --output /dev/null "$ENDPOINT"; then
          echo "$ENDPOINT is unreachable"
        fi
      '';
    };

  description = ''
    Reboots a server overnight when a deployment needs it, and goes back to the
    last generation that worked if the new one doesn't.

    Each night at `core.auto-reboot.time`, it reboots if the kernel, initrd, or
    kernel modules have changed since the last boot, or if a deployment was only
    set to boot next. It waits up to ${toString waitMinutes} minutes, then leaves
    it for the next night, while:

    - there's no generation to go back to
    - comin is busy, or its last deployment failed
    - a switch or Nix's nightly cleanup is running
    - someone is logged in
    - something is blocking shutdown with `systemd-inhibit`, as a backup should
    - Pangolin is unreachable, on a host that runs Newt

    A new generation gets ${toString tries} tries at booting. A try fails if the
    kernel panics, the initrd can't finish, or SSH or the internet isn't working
    after ${toString healthMinutes} minutes. If they all fail, the host goes back
    to the last generation that worked. `auto-reboot.service` then fails each
    night until you deploy something that doesn't need a reboot, or that has
    another kernel, initrd, or kernel modules.

    It doesn't try the failed kernel, initrd, and kernel modules again until
    another generation has worked. To try them again sooner, delete the files
    that its log names, and redeploy. For comin's last deployment, run
    `comin deployment submit-latest`.

    It can't help if the host freezes, and it doesn't roll back services' state.
    If even the last generation that worked can't finish its initrd (e.g., the
    disk died), the host keeps restarting.

    To see what it decided, run `journalctl -t auto-reboot` or
    `journalctl -t boot-health`.
  '';
in
{
  flake-file.inputs.nixos-boot-rollback.url = "github:dnlzro/nixos-boot-rollback";

  den.aspects.core.auto-reboot = {
    inherit description;

    settings.time = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      # Required, but null by default, so the aspect can say where to set it
      default = null;
      defaultText = lib.literalMD "none, required";
      example = "04:00 America/Toronto";
      description = ''
        A systemd calendar time (see `systemd.time(7)`). Leave an hour between
        hosts that depend on each other, which is enough for one to fail every
        try and go back. Required on every host that includes
        `core.auto-reboot`.
      '';
    };

    # What was last tried
    cache = "/var/lib/auto-reboot";

    nixos =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        inherit (host.settings.core.auto-reboot) time;
      in
      {
        imports = [
          (garden.lib.requireInput "nixos-boot-rollback" "core.auto-reboot").nixosModules.auto-reboot
        ];

        services.auto-reboot = {
          enable = true;
          inherit waitMinutes;
          time =
            if time != null then
              time
            else
              throw "core.auto-reboot: host ${host.name} includes core.auto-reboot, but doesn't set its time. Set `den.hosts.${host.system}.${host.name}.settings.core.auto-reboot.time`.";
          blockers = {
            comin = lib.mkIf (host.hasAspect den.aspects.core.comin) (
              lib.getExe (cominBlocker pkgs config.services.comin.package)
            );
            pangolin = lib.mkIf (host.hasAspect den.aspects.services.newt) (
              lib.getExe (pangolinBlocker pkgs config.services.newt.settings.endpoint)
            );
          };
        };

        services.boot-rollback = {
          healthSeconds = healthMinutes * 60;
          inherit tries;
        };
      };
  };

  perSystem =
    { pkgs, ... }:
    {
      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        auto-reboot-blockers = import ./_blockers-test.nix {
          inherit cominBlocker pangolinBlocker pkgs;
        };
      };
    };
}
