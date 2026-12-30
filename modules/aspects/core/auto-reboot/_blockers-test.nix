{
  cominBlocker,
  pangolinBlocker,
  pkgs,
}:
let
  comin = pkgs.writeShellScriptBin "comin" ''cat "$STATUS"'';
in
pkgs.runCommand "auto-reboot-blockers"
  {
    nativeBuildInputs = [
      (cominBlocker pkgs comin)
      (pangolinBlocker pkgs "file:///build/pangolin")
    ];
  }
  ''
    export STATUS=$PWD/status.json

    expect() {
      local actual
      actual=$("$1")
      if [[ $actual != "$2" ]]; then
        echo "expected \"$2\" from $1, but got \"$actual\""
        exit 1
      fi
    }

    expect comin-blocker "comin isn't responding"
    echo '{"deployer": {"deployment": {"status": "done"}}}' > "$STATUS"
    expect comin-blocker ""
    echo '{"builder": {"is_building": true}, "deployer": {"deployment": {"status": "done"}}}' > "$STATUS"
    expect comin-blocker "comin is busy"
    echo '{"builder": {"is_evaluating": true}}' > "$STATUS"
    expect comin-blocker "comin is busy"
    echo '{"deployer": {"is_deploying": true}}' > "$STATUS"
    expect comin-blocker "comin is busy"
    echo '{"deployer": {"deployment": {"status": "failed"}}}' > "$STATUS"
    expect comin-blocker "comin's last deployment didn't succeed (its status is \"failed\")"
    echo '{}' > "$STATUS"
    expect comin-blocker "comin's last deployment didn't succeed (its status is \"unknown\")"

    expect pangolin-blocker "file:///build/pangolin is unreachable"
    touch /build/pangolin
    expect pangolin-blocker ""

    touch $out
  ''
