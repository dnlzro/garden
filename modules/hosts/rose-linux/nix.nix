{ lib, ... }:
{
  # Override `core.nix`'s 30-day window for rose-linux's 31 GB partition
  den.aspects.rose-linux.nixos.nix.gc.options = lib.mkForce "--delete-older-than 7d";
}
