# Runs the REAL watcher from ../watcher.nix against stand-ins for socat, hyprctl and systemctl. The cases are in ./output-targets.bats.
{
  pkgs,
  lib,
  harness,
  ...
}: let
  # Replays $EVENTS as the Hyprland event socket; a `@monitors JSON` or `@clients JSON` line changes what hyprctl answers from then on.
  socat = pkgs.writeShellScriptBin "socat" ''
    while IFS= read -r line; do
      case "$line" in
        "@monitors "*) printf '%s' "''${line#@monitors }" >"$MONITORS" ;;
        "@clients "*) printf '%s' "''${line#@clients }" >"$CLIENTS" ;;
        *)
          echo "$line"
          # Past the watcher's drain, so each event gets its own reconcile.
          sleep 0.4
          ;;
      esac
    done <"$EVENTS"
  '';

  # Answers `-j monitors` and `-j clients` from $MONITORS and $CLIENTS, or fails while $HYPRCTL_FAIL is set.
  hyprctl = pkgs.writeShellScriptBin "hyprctl" ''
    if [ -n "''${HYPRCTL_FAIL:-}" ]; then
      echo "couldn't connect to the Hyprland socket" >&2
      exit 1
    fi
    case "$*" in
      "-j monitors") cat "$MONITORS" ;;
      "-j clients") cat "$CLIENTS" ;;
      *)
        echo "unexpected hyprctl call: $*" >&2
        exit 2
        ;;
    esac
  '';

  # Keeps the active units in $ACTIVE, one per line, and records each start and stop in $JOBS_LOG.
  systemctl = pkgs.writeShellScriptBin "systemctl" ''
    case "$*" in
      "--user list-units --plain --no-legend --state=active "*)
        pattern=''${*: -1}
        while read -r unit; do
          # shellcheck disable=SC2053 # $pattern is a glob
          if [[ $unit == $pattern ]]; then echo "$unit loaded active active $unit"; fi
        done <"$ACTIVE"
        ;;
      "--user start "*)
        echo "start $3" >>"$JOBS_LOG"
        echo "$3" >>"$ACTIVE"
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

  watcher = pkgs.callPackage ../watcher.nix {
    hyprland = hyprctl;
    systemd = systemctl;
    inherit socat;
  };
in
  harness.bats "output-targets-test" [./output-targets.bats] {
    nativeBuildInputs = [pkgs.jq];
    watcher = lib.getExe watcher;
  }
