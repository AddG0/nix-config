# Runs the REAL listener from ../listener.nix against stand-ins for socat, hyprctl and busctl. The cases are in ./popups-under-fullscreen.bats.
{
  pkgs,
  lib,
  harness,
  ...
}: let
  # Replays $EVENTS as the Hyprland event socket.
  socat = pkgs.writeShellScriptBin "socat" ''cat "$EVENTS"'';

  # Answers `-j clients` from $CLIENTS, or fails while $CLIENTS_FAIL is set; records each dispatch in $DISPATCHED and replies $DISPATCH_REPLY.
  hyprctl = pkgs.writeShellScriptBin "hyprctl" ''
    case "$1" in
      -j)
        if [ -n "''${CLIENTS_FAIL:-}" ]; then
          echo "couldn't connect to the Hyprland socket" >&2
          exit 1
        fi
        cat "$CLIENTS"
        ;;
      dispatch)
        shift
        echo "$*" >>"$DISPATCHED"
        echo "''${DISPATCH_REPLY:-ok}"
        ;;
      *)
        echo "unexpected hyprctl call: $*" >&2
        exit 2
        ;;
    esac
  '';

  # Answers from $PLAYERS, one `NAME PID STATUS` line per MPRIS player, or fails while $BUS_FAIL is set.
  busctl = pkgs.writeShellScriptBin "busctl" ''
    if [ -n "''${BUS_FAIL:-}" ]; then
      echo "Failed to connect to user scope bus" >&2
      exit 1
    fi
    case "$*" in
      "--user list --json=short")
        ${lib.getExe pkgs.jq} -R -s 'split("\n") | map(select(. != "") | split(" ") | {name: .[0], pid: (.[1] | tonumber)})' "$PLAYERS"
        ;;
      "--user --json=short get-property "*)
        status=$(${lib.getExe pkgs.gawk} -v name="$4" '$1 == name { print $3 }' "$PLAYERS")
        if [ -z "$status" ]; then
          echo "Failed to get property PlaybackStatus on $4: The name is not activatable" >&2
          exit 1
        fi
        printf '{"type":"s","data":"%s"}\n' "$status"
        ;;
      *)
        echo "unexpected busctl call: $*" >&2
        exit 2
        ;;
    esac
  '';

  listener = pkgs.callPackage ../listener.nix {
    hyprland = hyprctl;
    systemd = busctl;
    inherit socat;
  };
in
  harness.bats "popups-under-fullscreen-test" [./popups-under-fullscreen.bats] {
    nativeBuildInputs = [pkgs.jq];
    listener = lib.getExe listener;
  }
