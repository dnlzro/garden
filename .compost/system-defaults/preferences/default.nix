{ den, ... }: {
  den.aspects.darwin.system-defaults.preferences.includes =
    with den.aspects.darwin.system-defaults.preferences; [
      appearance
      dock
      inputs
      locale
      menubar
    ];
}
