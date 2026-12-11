# shellcheck shell=bash
# Holds the monitors given as arguments at their VR layout while SteamVR runs; the compositor backend prepended by watcher.nix applies and restores them.
# shellcheck disable=SC2034 # monitors: read by the backend
monitors=("$@")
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

restore_declared_modes() {
  restore_modes || echo "steamvr-refresh-rates: could not restore every monitor's declared mode" >&2
}

# pgrep -a's answer for one name, joined onto one line for the journal.
processes_named() {
  local found status=0
  found=$(pgrep -a -x "$1") || status=$?
  echo "pgrep -a -x $1: status $status${found:+, ${found//$'\n'/; }}"
}

# A compositor restarted mid-wait is a new process, so wait again until none are left.
restore_after_exit() {
  local name status ended="nothing: SteamVR was gone before the first wait"
  while true; do
    while steamvr_running; do
      for name in vrcompositor vrserver; do
        status=0
        pidwait -x "$name" || status=$?
        # 1: it exited before pidwait looked.
        if [ "$status" -gt 1 ]; then
          echo "steamvr-refresh-rates: pidwait -x $name failed with status $status; exiting so a restart restores the modes" >&2
          exit 1
        fi
        ended="pidwait -x $name returning $status"
      done
    done
    # pgrep has missed a vrserver in its first second, so only a second miss counts as gone.
    sleep 2
    steamvr_running || break
    echo "steamvr-refresh-rates: SteamVR reappeared after $ended; waiting again"
  done
  echo "steamvr-refresh-rates: SteamVR looked gone after $ended; $(processes_named vrserver); $(processes_named vrcompositor)"
  restore_declared_modes
}

if ! runtime=$(jq -er '.runtime[0]' "$vrpaths"); then
  echo "steamvr-refresh-rates: no SteamVR runtime registered in $vrpaths" >&2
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
  [ "$line" = "Setting up watches." ] || echo "steamvr-refresh-rates: inotifywait: $line" >&2
done
if [ "$established" = false ]; then
  echo "steamvr-refresh-rates: could not watch $bin for vrserver" >&2
  exit 1
fi

# A switch after the compositor has leased the headset comes too late to help, so only restore.
if steamvr_running; then
  echo "steamvr-refresh-rates: SteamVR was already running — restoring the declared modes once it exits"
  restore_after_exit
elif vr_layout_held; then
  echo "steamvr-refresh-rates: a previous run left the VR layout applied"
  restore_declared_modes
fi

# Every way SteamVR starts, from the library or from a VR game's own vrclient, execs this vrserver.
while IFS= read -r file; do
  [ "$file" = vrserver ] || continue
  if ! vrserver_started; then
    echo "steamvr-refresh-rates: vrserver was opened but no vrserver process appeared — leaving monitors as they are" >&2
    continue
  fi
  apply_vr_layout
  restore_after_exit
  # Opens queued during the session belong to it.
  dropped=0
  while IFS= read -r -t 0.2 file <&"$opened"; do
    if [ "$file" = vrserver ]; then dropped=$((dropped + 1)); fi
  done
  if [ "$dropped" -gt 0 ]; then
    # <4>: journald warning; a restore that came before SteamVR really exited drops its own start here.
    echo "<4>steamvr-refresh-rates: ignored $dropped vrserver opens queued during the session" >&2
  fi
done <&"$opened"
echo "steamvr-refresh-rates: stopped watching $bin for vrserver" >&2
exit 1
