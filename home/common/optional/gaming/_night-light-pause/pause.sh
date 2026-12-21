# night-light-pause pause|resume <monitor>: turns the monitor's night light off while a game shows there, and back on after only if it was on.
if [ "$#" -ne 2 ] || { [ "$1" != pause ] && [ "$1" != resume ]; }; then
  echo "usage: night-light-pause pause|resume <monitor>" >&2
  exit 2
fi
monitor=$2
unit="wlsunset@$monitor.service"
paused="${XDG_RUNTIME_DIR:?night-light-pause runs as a user service, which sets XDG_RUNTIME_DIR}/night-light-paused/$monitor"

case $1 in
pause)
  # Off by hand (`systemctl --user stop wlsunset@<monitor>`) stays off once the game leaves.
  if systemctl --user is-active --quiet "$unit"; then
    mkdir -p "${paused%/*}"
    touch "$paused"
    systemctl --user stop "$unit"
  fi
  ;;
resume)
  [ -e "$paused" ] || exit 0
  rm "$paused"
  # The game left because the monitor or session is going away; starting wlsunset now would cancel its stop.
  if [ -n "$(systemctl --user list-jobs --no-legend "output@$monitor.target")" ]; then
    exit 0
  fi
  # Not waited on: wlsunset@ is ordered before this unit, so its start would wait for this stop to finish.
  systemctl --user --no-block start "$unit"
  ;;
esac
