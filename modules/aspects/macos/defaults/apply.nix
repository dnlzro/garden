{ aspectPath, lib, ... }:
let
  description = ''
    Applies changes to macOS user defaults (`targets.darwin.defaults` and
    `targets.darwin.currentHostDefaults`) on switch, without logging out.

    On its own, Home Manager writes the new defaults, but running apps don't
    always notice. This aspect checks which managed domains actually changed
    during activation. Then it:

    1. restarts the apps that only read their domain at launch (see
       `restartApps` below), and
    2. runs `activateSettings -u`, so system-wide settings take effect

    If nothing changes, nothing is restarted.

    Every aspect under `macos.defaults` includes this one. Other aspects that
    write defaults can include it too:

      den.aspects.my-aspect = {
        includes = [ den.aspects.macos.defaults.apply ];
        homeManager.targets.darwin.defaults."com.apple.dock".tilesize = 40;
      };
  '';

  # Apps that only pick up changes to their domain after a restart
  restartApps = {
    "com.apple.dock" = "Dock";
    "com.apple.finder" = "Finder";
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, lib, ... }:
      let
        cfg = config.targets.darwin;
        q = lib.escapeShellArg;

        # Domains Home Manager will write; unset options are null
        writtenDomains =
          settings:
          lib.attrNames (
            lib.filterAttrs (_domain: attrs: lib.filterAttrs (_n: v: v != null) attrs != { }) settings
          );

        # Produce one entry per domain, with the arguments that read it
        domains =
          map (domain: {
            key = domain;
            args = q domain;
            app = restartApps.${domain} or null;
          }) (writtenDomains cfg.defaults)
          ++ map (domain: {
            key = "currentHost:${domain}";
            args = "-currentHost ${q domain}";
            app = null;
          }) (writtenDomains cfg.currentHostDefaults);

        read = domain: ''"$(/usr/bin/defaults read ${domain.args} 2>/dev/null || true)"'';
      in
      lib.mkIf (domains != [ ]) {
        # Activation steps share one shell, so the snapshot can stay in a
        # variable until after the defaults are written
        home.activation.snapshotDarwinDefaults = lib.hm.dag.entryBefore [ "setDarwinDefaults" ] ''
          declare -A oldDarwinDefaults=()
          ${lib.concatMapStrings (domain: ''
            oldDarwinDefaults[${q domain.key}]=${read domain}
          '') domains}
        '';

        home.activation.applyDarwinDefaults = lib.hm.dag.entryAfter [ "setDarwinDefaults" ] ''
          darwinDefaultsChanged=0
          ${lib.concatMapStrings (domain: ''
            if [[ "''${oldDarwinDefaults[${q domain.key}]}" != ${read domain} ]]; then
              darwinDefaultsChanged=1
              ${lib.optionalString (domain.app != null) ''
                verboseEcho "Restarting ${domain.app}, since ${domain.key} changed"
                run /usr/bin/killall -q ${q domain.app} || true
              ''}
            fi
          '') domains}

          if [[ $darwinDefaultsChanged -eq 1 ]]; then
            run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
          fi

          unset oldDarwinDefaults darwinDefaultsChanged
        '';
      };
  };
}
