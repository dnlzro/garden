# Aurora Silicon's hardware support (https://aurorasilicon.org)
{ garden, lib, ... }:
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
  };

  den.aspects.rose-linux.nixos = {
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

    aurora.desktop = "minimal";

    # Aurora only adds a reminder about boot updates, which doesn't work in fish.
    # Babelfish can't translate its `$-`, so every login shell printed an error.
    environment.loginShellInit = lib.mkForce "";

    # New Aurora installer images (Beta 4+) assign per-install UUIDs and
    # mount via `/dev/disk/aurora/{root,boot,efi}`
    aurora.imageLayout.perInstallDevices = true;

    # Aurora stops sshd from starting at boot (and opens the firewall once
    # this is enabled)
    aurora.openssh.startAtBoot = true;

    # Aurora turns on Flatpak and FEX guest Mesa by default, neither of which
    # is used here
    aurora.flatpak.enable = false;
    aurora.fexMesa.enable = false;

    # Tools for the Neural Engine. Test it with `omarchy-ane-smoke`.
    aurora.ane.enable = true;
  };
}
