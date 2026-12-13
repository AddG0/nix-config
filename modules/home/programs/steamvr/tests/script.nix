# Runs the REAL ../register-autolaunch.sh, ../register-driver.sh and ../session-watcher.sh against fixture SteamVR files and stand-ins for inotifywait, pgrep, pidwait and systemctl; the cases are in the .bats files.
{
  harness,
  pkgs,
  ...
}: let
  # Watches only $EXPECTED_BIN; starts $LAUNCHED once the watcher has checked for a running SteamVR, for $RUNS_FOR seconds; replays $OPENED.
  inotifywait = pkgs.writeShellScriptBin "inotifywait" ''
    dir=''${*: -1}
    echo "Setting up watches." >&2
    if [ "$dir" != "$EXPECTED_BIN" ]; then
      echo "Couldn't watch $dir: No such file or directory" >&2
      exit 1
    fi
    echo "Watches established." >&2
    if [ -n "''${LAUNCHED:-}" ]; then
      sleep 0.5
      printf '%s\n' $LAUNCHED >"$RUNNING"
      (sleep "$RUNS_FOR"; : >"$RUNNING") >/dev/null 2>&1 &
    fi
    cat "$OPENED"
  '';

  # A process counts as running while its name is a line of $RUNNING; pidwait returns once none of its names are.
  procps = pkgs.symlinkJoin {
    name = "procps-stand-in";
    paths = [
      # With $PGREP_MISS_ONCE set, the first lookup after that file fills reports no match, as a vrserver mid-start once did.
      (pkgs.writeShellScriptBin "pgrep" ''
        if [ -n "''${PGREP_MISS_ONCE:-}" ] && [ -s "$PGREP_MISS_ONCE" ] && [ ! -e "$PGREP_MISS_ONCE.missed" ]; then
          : >"$PGREP_MISS_ONCE.missed"
          exit 1
        fi
        list=false
        if [ "$1" = -a ]; then list=true; shift; fi
        [ "$1" = -x ] || exit 2
        grep -qx -- "$2" "$RUNNING" || exit 1
        if $list; then echo "1 $2"; fi
      '')
      (pkgs.writeShellScriptBin "pidwait" ''
        [ "$1" = -x ] || exit 2
        grep -qxE -- "$2" "$RUNNING" || exit 1
        while grep -qxE -- "$2" "$RUNNING"; do sleep 0.1; done
      '')
    ];
  };

  # Records `start|stop UNIT` in $COMMANDS; fails with $SYSTEMCTL_FAIL set. A started unit is active (its name in $ACTIVE) until stopped.
  systemctl = pkgs.writeShellScriptBin "systemctl" ''
    [ "$1" = --user ] || exit 2
    echo "$2 $3" >>"$COMMANDS"
    [ -z "''${SYSTEMCTL_FAIL:-}" ] || exit 1
    case $2 in
      start) echo "$3" >"$ACTIVE" ;;
      stop) : >"$ACTIVE" ;;
      *) exit 2 ;;
    esac
  '';
in
  harness.bats "steamvr-test" [./register-autolaunch.bats ./register-driver.bats ./session-watcher.bats] {
    nativeBuildInputs = [pkgs.jq inotifywait procps systemctl];
    register_autolaunch = "${../register-autolaunch.sh}";
    register_driver = "${../register-driver.sh}";
    session_watcher = "${../session-watcher.sh}";
  }
