# Firefox, for long videos. Aurora patches it to use the M1's hardware video
# decoder, which Zen can't use yet (see the note in apps.browsers.zen).
{
  den.aspects.rose-linux.nixos.programs.firefox = {
    enable = true;
    # The M1 has no AV1 hardware decoder, so fall back to VP9, H.264, or HEVC
    # instead of decoding AV1 on the CPU.
    preferences."media.av1.enabled" = false;
    # Match other apps' trackpad scrolling in Hyprland and Niri (the default is
    # 40). `preferences` can't set this, because Firefox's policies only allow
    # some prefs.
    autoConfig = ''
      defaultPref("apz.gtk.pangesture.pixel_delta_mode_multiplier", "25");
    '';
  };
}
