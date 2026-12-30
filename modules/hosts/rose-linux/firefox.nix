# Firefox, for long videos. Aurora patches it to use the M1's hardware video
# decoder, which Zen can't use yet (see the note in apps.browsers.zen).
{
  den.aspects.rose-linux.nixos.programs.firefox.enable = true;
}
