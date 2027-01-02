# Workarounds that Aurora doesn't have its own fix for yet. Each has a warning
# that shows once it does. They're warnings, not assertions, so that one being
# due doesn't hold back Aurora's updates.
{ garden, lib, ... }:
let
  aurora = garden.lib.requireInput "aurora" "rose-linux";
  auroraSources = builtins.fromJSON (builtins.readFile "${aurora}/sources.json");
  auroraModules = builtins.attrNames (builtins.readDir "${aurora}/modules");
in
{
  den.aspects.rose-linux.nixos =
    {
      config,
      options,
      pkgs,
      ...
    }:
    {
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
            "rose-linux: nixos-aurora now caps USB block writeback (`bdi/max_ratio`); drop the udev rule in modules/hosts/rose-linux/workarounds.nix."
          ]
        )
        (lib.mkIf (builtins.pathExists "${aurora}/modules/mpv.conf") [
          "rose-linux: nixos-aurora now ships `/etc/mpv/mpv.conf` (PR #876); drop the override in modules/hosts/rose-linux/workarounds.nix."
        ])
      ];
    };
}
