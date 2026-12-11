# Runs the REAL watcher from ../watcher.nix with each backend against stand-ins for inotifywait, pgrep, hyprctl and niri. The cases are in ./hyprland.bats and ./niri.bats.
{
  pkgs,
  lib,
  harness,
  ...
}: let
  # Watches only $EXPECTED_BIN; starts $LAUNCHED once the watcher has checked for a running SteamVR, for $RUNS_FOR seconds; replays $OPENED.
  inotifyTools = pkgs.writeShellScriptBin "inotifywait" ''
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

  # Each backend's held file: the fragment Hyprland sources, non-empty while held, and niri's marker.
  hyprlandHeld = "$XDG_RUNTIME_DIR/steamvr-refresh-rates.conf";
  niriHeld = "$XDG_RUNTIME_DIR/steamvr-refresh-rates.held";

  # Records a command in $COMMANDS, and in $HELD_COMMANDS too while `held` (a test expression) holds.
  record = held: ''
    echo "$*" >>"$COMMANDS"
    if ${held}; then echo "$*" >>"$HELD_COMMANDS"; fi
  '';

  # Replies $HYPRCTL_REPLY, or ok.
  hyprctl = pkgs.writeShellScriptBin "hyprctl" ''
    ${record ''[ -s "${hyprlandHeld}" ]''}
    echo "''${HYPRCTL_REPLY:-ok}"
  '';

  # Lists $NIRI_OUTPUTS; records `output …` requests and replies $NIRI_REPLY, or "Applied".
  niri = pkgs.writeShellScriptBin "niri" ''
    [ "$1 $2" = "msg --json" ] || exit 2
    shift 2
    case $1 in
      outputs) cat "$NIRI_OUTPUTS" ;;
      output)
        ${record ''[ -e "${niriHeld}" ]''}
        echo "''${NIRI_REPLY:-\"Applied\"}"
        ;;
      *) exit 2 ;;
    esac
  '';

  watcher = backend: compositor: held:
    lib.getExe (pkgs.callPackage ../watcher.nix {
      inherit backend compositor held procps;
      inotify-tools = inotifyTools;
    });
in
  harness.bats "steamvr-refresh-rates-test" [./hyprland.bats ./niri.bats] {
    nativeBuildInputs = [pkgs.coreutils pkgs.jq];
    # Each .bats file reaches the store alone, so a relative load would miss it.
    common = "${./_common.bash}";
    hyprland_watcher = watcher ../hyprland.sh hyprctl hyprlandHeld;
    niri_watcher = watcher ../niri.sh niri niriHeld;
  }
