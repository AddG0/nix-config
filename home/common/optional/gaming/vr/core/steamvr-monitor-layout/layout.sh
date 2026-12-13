# shellcheck shell=bash
# steamvr-monitor-layout apply|restore MONITOR...: holds the monitors at their VR layout, or puts back their declared modes; the compositor backend prepended by layout.nix does both.
action=${1:-}
[ "$#" -eq 0 ] || shift
# shellcheck disable=SC2034 # monitors: read by the backend
monitors=("$@")

case $action in
apply)
  # The layout frees a display head before vrcompositor leases the headset; once it runs, a switch is too late to help.
  if pgrep -x vrcompositor >/dev/null; then
    echo "steamvr-monitor-layout: SteamVR's compositor is already running — leaving monitors as they are"
    exit 0
  fi
  apply_vr_layout
  ;;
restore)
  restore_modes
  ;;
*)
  echo "usage: steamvr-monitor-layout apply|restore MONITOR..." >&2
  exit 2
  ;;
esac
