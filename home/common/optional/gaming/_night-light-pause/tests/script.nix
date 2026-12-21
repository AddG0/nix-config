# Runs the REAL pause/resume script from ../pause.nix against a stand-in systemctl. The cases are in ./night-light-pause.bats.
{
  pkgs,
  lib,
  harness,
  ...
}: let
  # Keeps the active units in $ACTIVE, answers list-jobs from $PENDING_JOBS, and records each start and stop in $JOBS_LOG.
  systemctl = pkgs.writeShellScriptBin "systemctl" ''
    case "$*" in
      "--user is-active --quiet "*) grep -qxF "$4" "$ACTIVE" ;;
      "--user list-jobs --no-legend "*) grep -F "$4" "$PENDING_JOBS" || true ;;
      "--user --no-block start "*)
        echo "start $4" >>"$JOBS_LOG"
        echo "$4" >>"$ACTIVE"
        ;;
      "--user stop "*)
        echo "stop $3" >>"$JOBS_LOG"
        grep -vxF "$3" "$ACTIVE" >"$ACTIVE.new" || true
        mv "$ACTIVE.new" "$ACTIVE"
        ;;
      *)
        echo "unexpected systemctl call: $*" >&2
        exit 2
        ;;
    esac
  '';
in
  harness.bats "night-light-pause-test" [./night-light-pause.bats] {
    pause = lib.getExe (pkgs.callPackage ../pause.nix {systemd = systemctl;});
  }
