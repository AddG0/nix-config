# shellcheck shell=bash
# Hyprland backend: each monitor is a file holding its declared monitorv2 block at its VR rate; $held is the fragment hyprland.conf sources after the declared ones.

# hyprctl exits 0 when Hyprland rejects a command, so the reply is the only signal.
hyprctl_accepted() {
  local reply
  reply=$(hyprctl "$@" 2>&1) || true
  if [ "$reply" != ok ]; then
    echo "steamvr-refresh-rates: hyprctl $* was rejected: $reply" >&2
    return 1
  fi
}

# shellcheck disable=SC2154 # held: prepended by watcher.nix
vr_rates_held() { [ -s "$held" ]; }

# Written in place, not renamed over: Hyprland's autoreload watches the file's inode for a finished write.
apply_vr_rates() {
  # shellcheck disable=SC2154 # monitors: set by watcher.sh
  if ! cat "${monitors[@]}" >"$held"; then
    echo "steamvr-refresh-rates: could not write the VR rates to $held — leaving monitors as they are" >&2
    return 0
  fi
  if hyprctl_accepted reload; then
    echo "steamvr-refresh-rates: SteamVR started — reloaded Hyprland with the VR rates in $held"
  fi
}

# Emptied before the reload, which SDR game mode reacts to.
restore_modes() {
  if ! : >"$held"; then
    echo "steamvr-refresh-rates: could not empty $held — monitors stay at their VR rates" >&2
    return 1
  fi
  hyprctl_accepted reload || return 1
  echo "steamvr-refresh-rates: reloaded Hyprland to restore the declared monitor modes"
}
