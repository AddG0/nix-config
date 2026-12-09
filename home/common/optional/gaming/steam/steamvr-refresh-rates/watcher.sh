# shellcheck shell=bash
# Holds the monitors given as arguments at their VR rates while SteamVR runs; the compositor backend prepended by watcher.nix applies and restores them.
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

hold_vr_rates() {
  # shellcheck disable=SC2154 # held: prepended by watcher.nix
  touch "$held"
  apply_vr_rates
}

# Cleared before restoring, which SDR game mode reacts to; put back if it fails, so the next start retries.
restore_declared_modes() {
  rm -f "$held"
  restore_modes || touch "$held"
}

# A compositor restarted mid-wait is a new process, so wait again until none are left.
restore_after_exit() {
  local name status
  while steamvr_running; do
    for name in vrcompositor vrserver; do
      pidwait -x "$name" && continue
      status=$?
      # 1: it exited before pidwait looked.
      if [ "$status" -ne 1 ]; then
        echo "steamvr-refresh-rates: pidwait -x $name failed with status $status; exiting so a restart restores the modes" >&2
        exit 1
      fi
    done
  done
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
elif [ -e "$held" ]; then
  echo "steamvr-refresh-rates: a previous run left the VR rates applied"
  restore_declared_modes
fi

# Every way SteamVR starts, from the library or from a VR game's own vrclient, execs this vrserver.
while IFS= read -r file; do
  [ "$file" = vrserver ] || continue
  if ! vrserver_started; then
    echo "steamvr-refresh-rates: vrserver was opened but no vrserver process appeared — leaving monitors as they are" >&2
    continue
  fi
  hold_vr_rates
  restore_after_exit
  # Opens queued during the session belong to it.
  while IFS= read -r -t 0.2 _ <&"$opened"; do :; done
done <&"$opened"
echo "steamvr-refresh-rates: stopped watching $bin for vrserver" >&2
exit 1
