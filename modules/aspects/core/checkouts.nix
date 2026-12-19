{ aspectPath, lib, ... }:
let
  description = ''
    Clone repos into place, if they aren't there yet:

      home.checkouts.notes = {
        path = "''${config.home.homeDirectory}/notes";
        url = "ssh://git@github.com/me/notes.git";
      };

    Missing checkouts are cloned in the background, at sign-in (a systemd user
    service on Linux, a launchd agent on macOS). On Linux, this waits for the
    user's agenix secrets (e.g., their SSH key; see secrets.ssh-keys). A failed
    clone is retried a few times, in case the network or the key isn't ready
    yet.

    A checkout that's already there is never touched, so this only matters on
    a new host (e.g., after the bootstrap).

    With `programs.jujutsu` enabled, repos are cloned with
    `jj git clone --colocate`; otherwise, with `git clone`.

    NOTE: A path that exists but isn't a checkout is left alone (with a message
    in the logs), so nothing is clobbered.
  '';

  checkoutType = lib.types.submodule {
    options = {
      path = lib.mkOption {
        type = lib.types.str;
        description = "Where to clone the repo. Nested checkouts are cloned after their parents.";
      };
      url = lib.mkOption {
        type = lib.types.str;
        description = "The repo's URL.";
      };
    };
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, pkgs, ... }:
      let
        cfg = config.home.checkouts;
        jj = config.programs.jujutsu;
        inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;

        # A parent's path is a prefix of its children's, so it sorts first
        checkouts = lib.sort (a: b: a.path < b.path) (lib.attrValues cfg);

        clone = pkgs.writeShellApplication {
          name = "clone-checkouts";
          runtimeInputs = [
            pkgs.git
            pkgs.openssh
          ]
          ++ lib.optional jj.enable jj.package;
          runtimeEnv = {
            CHECKOUTS = lib.concatMap (c: [
              c.path
              c.url
            ]) checkouts;
            USE_JJ = lib.boolToString jj.enable;
          };
          text = builtins.readFile ./checkouts-clone.bash;
        };
      in
      {
        options.home.checkouts = lib.mkOption {
          type = lib.types.attrsOf checkoutType;
          default = { };
          description = "Repos to clone into place, if they aren't there yet.";
        };

        config = lib.mkIf (cfg != { }) {
          systemd.user.services.checkouts = lib.mkIf isLinux {
            Unit = {
              Description = "Clone missing checkouts";
              After = [ "agenix.service" ];
            };
            Service = {
              Type = "oneshot";
              ExecStart = lib.getExe clone;
            };
            Install.WantedBy = [ "default.target" ];
          };

          launchd.agents.checkouts = lib.mkIf isDarwin {
            enable = true;
            config = {
              ProgramArguments = [ (lib.getExe clone) ];
              RunAtLoad = true;
              StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/checkouts.log";
            };
          };
        };
      };
  };
}
