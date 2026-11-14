{ lib, ... }:
let
  # Restart an app when its defaults domain changed during activation.
  # Per-user equivalent of the old nix-darwin activationScripts version: Home
  # Manager activation already runs as the activating user, so no
  # `launchctl asuser` wrapper is needed. Ordering is relative to
  # `setDarwinDefaults`, which applies Home Manager's `targets.darwin.defaults`
  # (dangling dag constraints are ignored, so this is safe even when no
  # defaults are managed).
  restartOnDefaultsChange = domain: app: {
    homeManager =
      { config, pkgs, ... }:
      let
        hashFile = "/tmp/hm-darwin-defaults-$UID/${lib.toLower app}-defaults-hash";
        sha256sum = "${pkgs.coreutils}/bin/sha256sum";
        cut = "${pkgs.coreutils}/bin/cut";
        readHash = "{ /usr/bin/defaults read ${domain} 2>/dev/null || echo \"__domain_missing__\"; } | ${sha256sum} | ${cut} -d' ' -f1";
      in
      {
        # Capture state before defaults are applied, so we can check if it changed and only restart when necessary
        home.activation."capture${app}DefaultsHash" = config.lib.dag.entryBefore [ "setDarwinDefaults" ] ''
          mkdir -p "$(dirname "${hashFile}")"
          ${readHash} > "${hashFile}"
        '';

        home.activation."restart${app}OnDefaultsChange" =
          config.lib.dag.entryAfter [ "setDarwinDefaults" ]
            ''
              if [[ -f "${hashFile}" ]]; then
                _previous=$(cat "${hashFile}" 2>/dev/null || echo "")
                _current=$(${readHash})
                if [[ "$_previous" != "$_current" ]]; then
                  echo >&2 "restarting ${app}..."
                  /usr/bin/killall -q ${app} || true
                fi
                rm -f "${hashFile}"
              fi
            '';
      };
  };
in
{
  den.aspects.darwin.system-defaults.scripts = {
    includes = [
      (restartOnDefaultsChange "com.apple.dock" "Dock")
      (restartOnDefaultsChange "com.apple.finder" "Finder")
    ];

    homeManager = { config, ... }: {
      home.activation.applyMacOSSettings = config.lib.dag.entryAfter [ "setDarwinDefaults" ] ''
        /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
      '';
    };
  };
}
