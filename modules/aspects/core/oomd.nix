let
  sessionMemory = {
    MemoryMin = "256M";
    MemoryLow = "512M";
  };
in
{
  den.aspects.core.oomd = {
    description = ''
      Keeps a NixOS desktop responsive when memory runs low. `systemd-oomd`
      closes apps, and never the compositor, bar, or audio, which also keep some
      memory to themselves.
    '';

    nixos.systemd = {
      # Propagate memory protection down to `session.slice` so the compositor,
      # bar, and audio aren't reclaimed under memory pressure
      slices.user.sliceConfig = sessionMemory;
      slices."user-".sliceConfig = sessionMemory;
      services."user@".serviceConfig = sessionMemory;

      user.slices = {
        # NixOS runs `systemd-oomd` with nothing to watch by default. Scoping it
        # to `app.slice` spares the compositor in `session.slice`.
        app.sliceConfig = {
          ManagedOOMMemoryPressure = "kill";
          ManagedOOMSwap = "kill";
        };
        session.sliceConfig = sessionMemory // {
          ManagedOOMMemoryPressure = "auto";
          ManagedOOMSwap = "auto";
        };
      };
    };
  };
}
