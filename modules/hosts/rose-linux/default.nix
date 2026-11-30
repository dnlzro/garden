# NixOS on rose (MacBook Air M1), alongside macOS, using Aurora Silicon's
# hardware support (https://aurorasilicon.org).
#
# Aurora's binary cache only has builds made against their pinned nixpkgs. So
# rather than building this host on that (older) nixpkgs, it uses this flake's
# nixpkgs, and only takes the hardware-specific packages from Aurora's own
# package set. Their store paths then match what's in Aurora's cache.
#
# Install with the Aurora installer (NixOS, minimal profile), naming the user
# "daniel" in the first-boot setup. Then, with a security key plugged in:
#
#   sudo nix run github:dnlzro/garden#bootstrap \
#     --override-input pleasance path:/var/empty -- rose-linux
#
# See modules/meta/bootstrap.
{
  den,
  inputs,
  lib,
  ...
}:
let
  inherit (inputs) aurora;
  inherit (aurora.inputs) apple-silicon;

  auroraOverlays = [
    apple-silicon.overlays.default
    aurora.overlays.default
  ];

  # Aurora's exact package set: their nixpkgs pin, plus their overlays
  auroraPkgs = import aurora.inputs.nixpkgs {
    system = "aarch64-linux";
    overlays = auroraOverlays;
  };

  # Packages that Aurora's overlays override, but that nothing else in nixpkgs
  # depends on, so swapping them in rebuilds nothing else
  overriddenLeaves = [
    "alsa-ucm-conf-asahi"
    "asahi-audio"
    "bankstown-lv2"
    "m1n1"
    "speakersafetyd"
  ];
in
{
  flake-file.inputs.aurora = {
    url = "github:aurora-silicon/nixos-aurora/channel-testing";
    # Keep Aurora's own nixpkgs pin (which their cache was built from), for
    # both it and the apple-silicon input it builds on
    inputs.nixpkgs.autoFollow = false;
    inputs.apple-silicon.inputs.nixpkgs.autoFollow = false;
  };
}
// lib.optionalAttrs (inputs ? aurora) {
  den.hosts.aarch64-linux.rose-linux = {
    users.daniel.classes = [ "homeManager" ];
  };

  den.aspects.rose-linux = {
    includes = with den.aspects; [
      roles.default
      core.sshd
      core.mdns
      # Adds this host's users to `wheel` (and `networkmanager`)
      den.batteries.primary-user
    ];

    nixos = {
      imports = [
        apple-silicon.nixosModules.default
        aurora.nixosModules.default
        aurora.nixosModules.installed
        # The installer's disk layout (filesystems, mounts and GRUB setup),
        # with mutable users, so the account and password made at first boot
        # are kept
        aurora.nixosModules.image
      ];

      # Don't apply apple-silicon's overlay to this flake's nixpkgs; its
      # packages come from auroraPkgs instead (below)
      hardware.asahi.enable = true;
      hardware.asahi.overlay = null;

      nixpkgs.overlays = [
        (
          _: prev:
          let
            # Every package the overlays add (rather than override). Nothing in
            # nixpkgs depends on them, so they're safe to take from auroraPkgs.
            added = lib.pipe auroraOverlays [
              (lib.concatMap (overlay: lib.attrNames (overlay auroraPkgs auroraPkgs)))
              (lib.filter (name: !(prev ? ${name})))
            ];
          in
          lib.genAttrs (added ++ overriddenLeaves) (name: auroraPkgs.${name})
        )
      ];

      # Packages lots of others depend on are only swapped in where the system
      # uses them; overriding them in nixpkgs would rebuild everything that
      # depends on them, without any cache
      hardware.graphics.package = auroraPkgs.mesa;
      hardware.sensor.iio.package = auroraPkgs.iio-sensor-proxy;
      services.fprintd.package = auroraPkgs.fprintd;
      services.power-profiles-daemon.package = auroraPkgs.power-profiles-daemon;
      services.udisks2.package = auroraPkgs.udisks;
      services.upower.package = auroraPkgs.upower;

      # Both expect pkgs.mesa to be Aurora's Mesa. They're only needed for x86
      # games (FEX) and Flatpak apps.
      aurora.fexMesa.enable = false;
      aurora.flatpak.enable = false;

      aurora.desktop = "minimal";

      # Aurora stops sshd from starting at boot, and keeps port 22 closed
      aurora.openssh.startAtBoot = true;
      services.openssh.openFirewall = true;

      # The filesystem UUIDs of the installed image (Aurora NixOS, minimal).
      # They're pinned here, like the installer's own /etc/nixos/machine.nix
      # does, so they stay put if Aurora's defaults change later.
      aurora.imageLayout = lib.mkForce {
        rootUUID = "3e38403c-c023-5cd8-ad8a-2b5201ea9a1e";
        bootUUID = "8fa8c04c-7c24-55db-bbf5-5b077e43a6a5";
        efiUUID = "1F0F-7CA6";
      };

      # Every Aurora NixOS image so far starts at 26.05 (see Aurora's
      # scripts/build-image)
      system.stateVersion = "26.05";
    };
  };
}
