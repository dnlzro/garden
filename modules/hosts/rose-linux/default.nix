{
  den,
  garden,
  lib,
  ...
}:
let
  aurora = garden.lib.requireInput "aurora" "rose-linux";
  inherit (aurora.inputs) apple-silicon;
  auroraSources = builtins.fromJSON (builtins.readFile "${aurora}/sources.json");
  auroraModules = builtins.attrNames (builtins.readDir "${aurora}/modules");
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
      den.batteries.primary-user
    ];

    nixos =
      {
        config,
        options,
        pkgs,
        ...
      }:
      {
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

        # Not `services.automatic-timezoned`: on a phone hotspot, it goes by the
        # carrier's IP address, which can be in another province
        time.timeZone = "America/Toronto";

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

        # Aurora adds a CPU power budget to the Power Saver profile. Switch
        # profiles with `powerprofilesctl`.
        services.power-profiles-daemon.enable = true;

        # UPower defaults to HybridSleep, which needs hibernation support and a
        # disk swap area. Aurora's kernel leaves hibernation out and this host
        # only uses in-RAM zram swap, so make the clean shutdown fallback
        # explicit.
        services.upower.criticalPowerAction = "PowerOff";

        # Aurora configures GameMode to pin games to P-cores while keeping
        # `schedutil`, but only turns it on for KDE and GNOME.
        programs.gamemode.enable = true;

        # Temporary until `nixos-aurora` bumps `aurora-firstboot` past
        # 3ef4cd0df1 and `aurora-power-modes` takes over Wi-Fi power saving
        # (`wifi_ps`, enabled on battery and in Power Saver).
        networking.networkmanager.wifi.powersave = true;

        # Bound USB-attached block devices so sustained external writes can't
        # fill the global writeback cache and stall writes to the internal SSD
        # (fedora-aurora#1298, alarm-aurora#1122).
        services.udev.extraRules = ''
          ACTION=="add|change", SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", SUBSYSTEMS=="usb", ATTR{bdi/max_ratio}="40", ATTR{bdi/strict_limit}="1"
        '';

        # Aurora's Apple Silicon mpv defaults (nixos-aurora#876): hardware video
        # decoding, no redundant Vulkan async queues, and no uncompressed
        # RGBA16F swapchains for standard-gamut SDR video.
        environment.etc."mpv/mpv.conf".text = ''
          hwdec=auto-safe
          vulkan-async-compute=no
          vulkan-async-transfer=no

          [aurora-sdr]
          profile-desc=Disable colorspace hint on standard-gamut SDR video
          profile-cond=get("video-params/gamma") ~= nil and get("video-params/gamma") ~= "pq" and get("video-params/gamma") ~= "hlg" and get("video-params/gamma") ~= "scrgb" and get("video-params/gamma") ~= "v-log" and get("video-params/gamma") ~= "s-log1" and get("video-params/gamma") ~= "s-log2" and get("video-params/colormatrix") ~= "dolbyvision" and get("video-params/sig-peak", 1) <= 1 and (get("video-params/primaries") == "bt.709" or get("video-params/primaries") == "bt.601-525" or get("video-params/primaries") == "bt.601-625")
          profile-restore=copy
          target-colorspace-hint=no

          [default]
        '';

        # Workarounds to drop once Aurora has its own. These are warnings, not
        # assertions, so that one being due doesn't hold back Aurora's updates.
        warnings = lib.mkMerge [
          (lib.mkIf (auroraSources.aurora-firstboot.commit != "3ef4cd0df1703c17966f24f92a19431f85c492e9") [
            "rose-linux: aurora-firstboot was updated; check if aurora-power-modes now manages Wi-Fi power save (`wifi_ps`) and drop `networking.networkmanager.wifi.powersave`."
          ])
          (lib.mkIf (options.aurora ? qos || pkgs ? aurora-qos || config.systemd.services ? aurora-qos) [
            "rose-linux: aurora-qos is now available in nixos-aurora; enable it and remove this warning."
          ])
          (lib.mkIf
            (
              lib.any (name: lib.hasInfix "usb-bdi" name) auroraModules
              || lib.hasInfix "bdi/max_ratio" (builtins.readFile "${aurora}/modules/platform.nix")
              || lib.hasInfix "bdi/max_ratio" (builtins.readFile "${aurora}/modules/system-fixes.nix")
            )
            [
              "rose-linux: nixos-aurora now caps USB block writeback (`bdi/max_ratio`); drop the udev rule in modules/hosts/rose-linux/default.nix."
            ]
          )
          (lib.mkIf (builtins.pathExists "${aurora}/modules/mpv.conf") [
            "rose-linux: nixos-aurora now ships `/etc/mpv/mpv.conf` (PR #876); drop the override in modules/hosts/rose-linux/default.nix."
          ])
        ];

        # Tools for the Neural Engine. Test it with `omarchy-ane-smoke`.
        aurora.ane.enable = true;

        system.stateVersion = "26.05";
      };
  };
}
