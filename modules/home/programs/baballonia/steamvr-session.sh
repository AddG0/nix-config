# shellcheck shell=bash
# Runs Baballonia until it or vrserver exits, since its gaze link dies with vrserver; the service manager stops whatever is left.
baballonia &
app=$!
pidwait -x vrserver &
steamvr=$!
status=0
wait -n "$app" "$steamvr" || status=$?
if ! kill -0 "$app" 2>/dev/null; then
  echo "baballonia-steamvr-session: Baballonia exited (status $status)"
  exit "$status"
fi
echo "baballonia-steamvr-session: SteamVR exited; stopping Baballonia"
