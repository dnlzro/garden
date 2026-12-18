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

  # Aurora's binary cache only has builds made against Aurora's pinned nixpkgs.
  # So this host builds on this flake's nixpkgs, which is newer, and takes only
  # the hardware-specific packages from this package set. Their store paths then
  # match what's in Aurora's cache.
  auroraPkgs = import aurora.inputs.nixpkgs {
    system = "aarch64-linux";
    overlays = auroraOverlays;
  };

  # Packages that Aurora's overlays override, but that nothing else in nixpkgs
  # depends on; swapping them in rebuilds nothing else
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
    # Keep Aurora's own nixpkgs pin (which their cache was built from)
    inputs.nixpkgs.autoFollow = false;
    inputs.apple-silicon.inputs.nixpkgs.autoFollow = false;
  };
}
// lib.optionalAttrs (inputs ? aurora) {
  den.hosts.aarch64-linux.rose-linux = {
    users.daniel.classes = [ "homeManager" ];
  };

  den.aspects.rose-linux = {
    description = ''
      NixOS on rose (MacBook Air M1), alongside macOS, with Aurora Silicon's
      hardware support (https://aurorasilicon.org).
    '';

    includes = with den.aspects; [
      roles.base
      core.sshd
      core.mdns
      den.batteries.primary-user
    ];

    nixos = {
      imports = [
        apple-silicon.nixosModules.default
        aurora.nixosModules.default
        aurora.nixosModules.installed
        # Sets the installer's filesystems and mounts, and keeps users mutable,
        # so the account and password made at first boot stay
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

      # Aurora's parity manifest reads `pkgs.mesa.auroraCommit`, which only
      # Aurora's Mesa has, and pkgs.mesa isn't Aurora's here (see above)
      environment.etc."aurora/parity.json".enable = false;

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

      system.stateVersion = "26.05";
    };
  };
}
