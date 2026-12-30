# The M1 has no AV1 hardware decoder, so fall back to VP9, H.264, or HEVC
# instead of decoding AV1 on the CPU.
{
  den.aspects.rose-linux.homeManager.programs.zen-browser.profiles.Default.settings."media.av1.enabled" =
    false;
}
