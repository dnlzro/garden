{
  den.aspects.rose-linux.homeManager.programs.zen-browser.profiles.Default.settings = {
    # The M1 has no AV1 hardware decoder, so fall back to VP9, H.264, or HEVC
    # instead of decoding AV1 on the CPU.
    "media.av1.enabled" = false;
    # Match other apps' trackpad scrolling in Hyprland and Niri (the default is
    # 40)
    "apz.gtk.pangesture.pixel_delta_mode_multiplier" = "25";
  };
}
