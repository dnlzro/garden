{
  config,
  den,
  garden,
  inputs,
  lib,
  ...
}:
let
  aurora = garden.lib.requireInput "aurora" "rose-linux";
  inherit (aurora.inputs) apple-silicon;
in
{
  flake-file.inputs.aurora = {
    url = "github:aurora-silicon/nixos-aurora/channel-testing";
    # Keep Aurora's own nixpkgs pin (which their cache was built from)
    inputs.nixpkgs.autoFollow = false;
    inputs.apple-silicon.inputs.nixpkgs.autoFollow = false;
  };

  den.hosts.aarch64-linux.rose-linux = {
    # Build on Aurora's pinned nixpkgs so Aurora's overlays hit its binary cache
    instantiate = aurora.inputs.nixpkgs.lib.nixosSystem;
    users.daniel.classes = [ "homeManager" ];
  };

  den.aspects.rose-linux = {
    description = ''
      NixOS on rose (MacBook Air M1), alongside macOS, with Aurora Silicon's
      hardware support (https://aurorasilicon.org).
    '';

    includes = with den.aspects; [
      roles.base
      roles.linux-workstation
      core.sshd
      core.mdns
      services.pangolin-cli
      core.mac-trackpad
      # On trial, beside Sway
      apps.hyprland
      den.batteries.primary-user
    ];

    nixos = {
      imports = [
        apple-silicon.nixosModules.default
        aurora.nixosModules.default
        aurora.nixosModules.installed
        # Sets the installer's filesystems and mounts
        aurora.nixosModules.image
      ];

      nixpkgs.overlays = [
        apple-silicon.overlays.default
        aurora.overlays.default
      ];

      # Keep Home Manager on this flake's nixpkgs while NixOS stays on
      # Aurora's pin
      home-manager = {
        useGlobalPkgs = false;
        sharedModules = [
          {
            _module.args.pkgsPath = inputs.nixpkgs;
            nixpkgs.overlays = builtins.attrValues config.flake.overlays;
          }
        ];
      };

      # Not `services.automatic-timezoned`: on a phone hotspot, it goes by the
      # carrier's IP address, which can be in another province
      time.timeZone = "America/Toronto";

      aurora.desktop = "minimal";

      # New Aurora installer images (Beta 4+) assign per-install UUIDs and
      # mount via `/dev/disk/aurora/{root,boot,efi}`
      aurora.imageLayout.perInstallDevices = true;

      # Aurora stops sshd from starting at boot (and opens the firewall once
      # this is enabled)
      aurora.openssh.startAtBoot = true;

      # Aurora installs its graphics drivers for Flatpak apps before the login
      # screen, which holds it up. Nothing at the login screen uses them.
      systemd.services.aurora-flatpak-gl.before = lib.mkForce [ "multi-user.target" ];

      # Aurora leaves Touch ID off at login. ReGreet logs in through greetd,
      # which uses the `login` PAM service.
      security.pam.services.login.fprintAuth = true;

      # Aurora adds a CPU power budget to the Power Saver profile. Switch
      # profiles with `powerprofilesctl`.
      services.power-profiles-daemon.enable = true;

      # Aurora leaves this off without one of its desktops
      zramSwap.enable = true;

      # Tools for the Neural Engine. Test it with `omarchy-ane-smoke`.
      aurora.ane.enable = true;

      system.stateVersion = "26.05";
    };
  };
}
