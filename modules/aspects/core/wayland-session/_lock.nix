# Commands that lock the screen, and what they need to check a password
{
  config,
  lib,
  pkgs,
  ...
}:
let
  lock-screen = pkgs.writeShellApplication {
    name = "lock-screen";
    runtimeInputs = [
      config.systemd.package
      pkgs.coreutils
      pkgs.dconf
      # For `gdbus`
      pkgs.glib
      pkgs.grim
      pkgs.hyprlock
      pkgs.jq
      pkgs.quickshell
      pkgs.swayidle
      pkgs.util-linux
    ]
    ++ lib.optional config.services.fprintd.enable config.services.fprintd.package;
    runtimeEnv = {
      SCREEN = "${../login-screen/screen}/lock.qml";
      HYPRLOCK_CONFIG = "${./hyprlock.conf}";
      SLEEP_AFTER_SECONDS = 30;
      # Its exit code once it's unlocked
      UNLOCKED = 10;
      # The script starts it again after a crash, so it shouldn't do that too
      QS_DISABLE_CRASH_HANDLER = 1;
    };
    text = builtins.readFile ./lock-screen.bash;
  };

  # Runs for the whole session, and locks before any sleep, including closing the
  # lid. The machine stays awake until this finishes, for 5 seconds at most.
  lock-on-sleep = pkgs.writeShellApplication {
    name = "lock-on-sleep";
    runtimeInputs = [
      lock-screen
      pkgs.coreutils
      pkgs.swayidle
    ];
    text = ''
      # shellcheck disable=SC2016
      exec swayidle -w before-sleep '
        lock-screen --stay-awake &
        for _ in $(seq 40); do
          [ ! -e "$XDG_RUNTIME_DIR/lock-screen/locked" ] || break
          sleep 0.1
        done
      '
    '';
  };
in
{
  environment.systemPackages = [
    lock-screen
    lock-on-sleep
  ];

  security.pam.services = {
    # Only for the password. Both lock screens ask fprintd about fingers
    # themselves, so they can wait for either one. `login` has what Aurora adds to
    # turn Touch ID back on after too many wrong fingers.
    lock-screen.text = ''
      auth substack login
      account include login
    '';
    login.fprintAuth = false;
    hyprlock.fprintAuth = false;
  };
}
