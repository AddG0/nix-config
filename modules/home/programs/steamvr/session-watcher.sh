# shellcheck shell=bash
# steamvr-session-watcher TARGET: starts TARGET when SteamVR's vrserver starts and stops it once SteamVR has exited.
target=${1:?usage: steamvr-session-watcher TARGET}
vrpaths="${XDG_CONFIG_HOME:-$HOME/.config}/openvr/openvrpaths.vrpath"

steamvr_running() { pgrep -x vrserver >/dev/null || pgrep -x vrcompositor >/dev/null; }

# exec opens the binary a moment before the process carries its name.
vrserver_started() {
  local _
  for _ in {1..20}; do
    pgrep -x vrserver >/dev/null && return 0
    sleep 0.1
  done
  return 1
}

# pgrep -a's answer for one name, joined onto one line for the journal.
processes_named() {
  local found status=0
  found=$(pgrep -a -x "$1") || status=$?
  echo "pgrep -a -x $1: status $status${found:+, ${found//$'\n'/; }}"
}

start_session() {
  if systemctl --user start "$target"; then
    echo "steamvr-session: started $target"
  else
    echo "steamvr-session: could not start $target" >&2
  fi
}

stop_session() {
  systemctl --user stop "$target" || echo "steamvr-session: could not stop $target" >&2
}

# A compositor restarted mid-wait is a new process, so wait again until none are left.
wait_for_exit() {
  local name status ended="nothing: SteamVR was gone before the first wait"
  while true; do
    while steamvr_running; do
      for name in vrcompositor vrserver; do
        status=0
        pidwait -x "$name" || status=$?
        # 1: it exited before pidwait looked.
        if [ "$status" -gt 1 ]; then
          echo "steamvr-session: pidwait -x $name failed with status $status; exiting so a restart picks the session up" >&2
          exit 1
        fi
        ended="pidwait -x $name returning $status"
      done
    done
    # pgrep has missed a vrserver in its first second, so only a second miss counts as gone.
    sleep 2
    steamvr_running || break
    echo "steamvr-session: SteamVR reappeared after $ended; waiting again"
  done
  echo "steamvr-session: SteamVR looked gone after $ended; $(processes_named vrserver); $(processes_named vrcompositor) — stopping $target"
}

if ! runtime=$(jq -er '.runtime[0]' "$vrpaths"); then
  echo "steamvr-session: no SteamVR runtime registered in $vrpaths" >&2
  exit 1
fi
bin="$runtime/bin/linux64"

# Watching before the already-running check, so a start in between is still seen.
exec {opened}< <(inotifywait --monitor --event open --format %f "$bin" 2>&1)
established=false
while IFS= read -r line <&"$opened"; do
  if [ "$line" = "Watches established." ]; then
    established=true
    break
  fi
  [ "$line" = "Setting up watches." ] || echo "steamvr-session: inotifywait: $line" >&2
done
if [ "$established" = false ]; then
  echo "steamvr-session: could not watch $bin for vrserver" >&2
  exit 1
fi

if steamvr_running; then
  echo "steamvr-session: SteamVR was already running — joining its session"
  start_session
  wait_for_exit
fi
# Also ends a session that outlived the previous watcher.
stop_session

# Every way SteamVR starts, from the library or from a VR game's own vrclient, execs this vrserver.
while IFS= read -r file; do
  [ "$file" = vrserver ] || continue
  if ! vrserver_started; then
    echo "steamvr-session: vrserver was opened but no vrserver process appeared — not starting $target" >&2
    continue
  fi
  start_session
  wait_for_exit
  stop_session
  # Opens queued during the session belong to it.
  dropped=0
  while IFS= read -r -t 0.2 file <&"$opened"; do
    if [ "$file" = vrserver ]; then dropped=$((dropped + 1)); fi
  done
  if [ "$dropped" -gt 0 ]; then
    # <4>: journald warning; a stop that came before SteamVR really exited drops its own start here.
    echo "<4>steamvr-session: ignored $dropped vrserver opens queued during the session" >&2
  fi
done <&"$opened"
echo "steamvr-session: stopped watching $bin for vrserver" >&2
exit 1
