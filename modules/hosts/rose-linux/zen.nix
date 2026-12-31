{
  den.aspects.rose-linux.homeManager.programs.zen-browser.profiles.Default.settings = {
    # The M1 has no AV1 hardware decoder, so fall back to VP9, H.264, or HEVC
    # instead of decoding AV1 on the CPU.
    "media.av1.enabled" = false;
    # Match other apps' trackpad scrolling in Niri (the default is 40)
    "apz.gtk.pangesture.pixel_delta_mode_multiplier" = "25";
    # Zen sets this to 200, which makes trackpad scrolling twice as fast as in
    # Firefox (the default is 100)
    "mousewheel.default.delta_multiplier_y" = 100;
  };
}
