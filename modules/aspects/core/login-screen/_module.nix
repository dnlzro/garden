{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.garden.login-screen;
  niri = config.programs.niri.package;
  state = "/var/lib/login-screen";
  # Writing to this stops waiting for a finger
  cancel = "/run/login-screen/cancel";
  # Exists while there's a login screen that knows how to do that
  running = "/run/login-screen/greeter/running";

  touch-id = pkgs.writeShellApplication {
    name = "login-touch-id";
    runtimeInputs = [
      config.services.fprintd.package
      pkgs.coreutils
      pkgs.util-linux
    ];
    runtimeEnv = {
      CANCEL = cancel;
      RUNNING = running;
      MAX_MISMATCHES = 3;
    };
    text = builtins.readFile ./touch-id.bash;
  };

  fontconfig = pkgs.writeText "login-screen-fonts.conf" ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <include>/etc/fonts/fonts.conf</include>
      ${lib.optionalString (cfg.fonts != null) ''<include ignore_missing="yes">${cfg.fonts}</include>''}
    </fontconfig>
  '';

  screen = pkgs.writeShellApplication {
    name = "login-screen";
    runtimeInputs = [
      niri
      pkgs.coreutils
      # For `gdbus`
      pkgs.glib
      pkgs.quickshell
      config.systemd.package
    ];
    text = ''
      # Quickshell only exits normally once someone has signed in
      if quickshell --path ${./screen}; then
        touch "$XDG_RUNTIME_DIR/signed-in"
      fi
      niri msg action quit --skip-confirmation
    '';
  };

  # There are no key bindings, so there's nothing to open from the login screen.
  # Niri still handles the power button, and switches consoles with
  # Ctrl+Alt+F1 to F12.
  niriConfig = pkgs.writeText "login-screen-niri.kdl" ''
    input {
        touchpad {
            tap
            natural-scroll
        }
    }
    layout {
        background-color "#111111"
    }
    cursor {
        ${lib.optionalString (cfg.cursorTheme != null) ''xcursor-theme "macOS"''}
        xcursor-size 24
    }
    hotkey-overlay {
        skip-at-startup
    }
    gestures {
        hot-corners {
            off
        }
    }
    xwayland-satellite {
        off
    }
    binds {
    }
    spawn-at-startup "${lib.getExe screen}"
  '';

  checkedNiriConfig = pkgs.runCommandLocal "login-screen-niri-checked.kdl" { } ''
    ${lib.getExe niri} validate --config ${niriConfig}
    cp ${niriConfig} $out
  '';

  # Anything printed on the console, even by a shell's startup files, would show
  # before Niri does, and again once it quits
  session = pkgs.writeShellScript "start-session" ''
    exec ${lib.getExe' config.systemd.package "systemd-cat"} --identifier=niri-session niri-session
  '';

  start = pkgs.writeShellApplication {
    name = "start-login-screen";
    runtimeInputs = [
      niri
      pkgs.coreutils
      config.systemd.package
    ];
    runtimeEnv = {
      CANCEL = cancel;
      LOGIN_USER = cfg.user;
      LOGIN_COMMAND = session;
      FONTCONFIG_FILE = fontconfig;
      # The greeter's home is read-only, so fonts and shaders would otherwise be
      # processed again at every boot
      XDG_CACHE_HOME = "${state}/cache";
    }
    // lib.optionalAttrs (cfg.latitude != null && cfg.longitude != null) {
      LATITUDE = cfg.latitude;
      LONGITUDE = cfg.longitude;
    }
    // lib.optionalAttrs (cfg.cursorTheme != null) {
      XCURSOR_PATH = "${cfg.cursorTheme}/share/icons";
    };
    text = ''
      signed_in=$XDG_RUNTIME_DIR/signed-in
      rm -f "$signed_in"
      touch ${running}
      trap 'rm -f ${running}' EXIT

      # The console shows for a moment before and after, so keep it blank: hide the
      # cursor, and send logs to the journal
      printf '\e[?25l\e[H\e[2J'
      systemd-cat --identifier=login-screen niri --config ${checkedNiriConfig} || true

      if [[ -e $signed_in ]]; then
        exit
      fi

      # Something crashed. Let go of the login it had started, and ask here instead.
      rm -f ${running}
      timeout 1 sh -c "printf x > '$CANCEL'" || true
      printf '\e[?25h\e[H\e[2JThe login screen crashed. To see why, run: journalctl -t login-screen\n\n'
      ${lib.getExe' config.services.greetd.package "agreety"} --cmd niri-session
    '';
  };
in
{
  options.garden.login-screen = {
    enable = lib.mkEnableOption "the Quickshell login screen";
    user = mkOption {
      type = types.str;
      description = "Who signs in.";
    };
    fonts = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "A folder of extra fontconfig files.";
    };
    cursorTheme = mkOption {
      type = types.nullOr types.package;
      default = null;
      description = "A package with the `macOS` cursor theme.";
    };
    latitude = mkOption {
      type = types.nullOr types.number;
      default = null;
      description = "Where to check whether the sun is up. It's always dark without it.";
    };
    longitude = mkOption {
      type = types.nullOr types.number;
      default = null;
      description = "See `latitude`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.greetd = {
      enable = true;
      settings.default_session.command = lib.getExe start;
    };

    # NixOS uses `idle`, which waits up to 5 seconds for every other service to
    # finish starting, to keep boot messages off a text greeter
    systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";

    # GRUB says what it's booting, which would stay on screen until the login screen
    # starts. Its menu and errors still show.
    boot.loader.grub.extraPerEntryConfig = "clear";

    # The kernel always says that it's restarting, unless it's told to print
    # nothing. This runs right before that, after systemd has turned messages up.
    systemd.shutdownRamfs.contents."/etc/systemd/system-shutdown/quiet-console".source =
      pkgs.writeShellScript "quiet-console" ''
        echo 0 > /proc/sys/kernel/printk
      '';

    # Niri handles the power button
    services.logind.settings.Login.HandlePowerKey = "ignore";

    systemd.tmpfiles.settings.login-screen = {
      ${state}.d = {
        user = "greeter";
        group = "greeter";
        mode = "0750";
      };
      "/run/login-screen".d.mode = "0755";
      "/run/login-screen/greeter".d = {
        user = "greeter";
        group = "greeter";
        mode = "0755";
      };
      # Only the login screen can write to it, and only root can read it
      ${cancel}.p = {
        group = "greeter";
        mode = "0620";
      };
    };

    security.pam.services = lib.mkIf config.services.fprintd.enable {
      # greetd uses the rules of `login` too, and that would ask for a finger again
      login.fprintAuth = false;
      # Before the password. If it fails or gets cancelled, PAM moves on.
      greetd.rules.auth.touch-id = {
        order = config.security.pam.services.greetd.rules.auth.login.order - 10;
        control = "sufficient";
        modulePath = "${config.security.pam.package}/lib/security/pam_exec.so";
        args = [
          "quiet"
          "stdout"
          # Or else it would keep the sensor if greetd stopped
          (lib.getExe' pkgs.util-linux "setpriv")
          "--pdeathsig"
          "TERM"
          (lib.getExe touch-id)
        ];
      };
    };
  };
}
