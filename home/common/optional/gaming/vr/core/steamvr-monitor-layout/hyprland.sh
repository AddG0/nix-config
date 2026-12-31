# shellcheck shell=bash
# Hyprland backend: each monitor is a file holding its declared hl.monitor rule at its VR layout; $held is the fragment hyprland.lua loads after the declared ones.

# hyprctl exits non-zero only on some rejections, so go by the reply.
hyprctl_accepted() {
  local reply
  reply=$(hyprctl "$@" 2>&1) || true
  if [ "$reply" != ok ]; then
    echo "steamvr-monitor-layout: hyprctl $* was rejected: $reply" >&2
    return 1
  fi
}

# shellcheck disable=SC2154 # held: prepended by layout.nix
vr_layout_held() { [ -s "$held" ]; }

# Written in place, not renamed over: Hyprland's autoreload watches the file's inode for a finished write.
apply_vr_layout() {
  # shellcheck disable=SC2154 # monitors: set by layout.sh
  if ! cat "${monitors[@]}" >"$held"; then
    echo "steamvr-monitor-layout: could not write the VR layout to $held — leaving monitors as they are" >&2
    return 0
  fi
  if hyprctl_accepted reload; then
    echo "steamvr-monitor-layout: SteamVR started — reloaded Hyprland with the VR layout in $held"
  fi
}

# Emptied before the reload, which SDR game mode reacts to.
restore_modes() {
  if ! : >"$held"; then
    echo "steamvr-monitor-layout: could not empty $held — monitors stay at their VR layout" >&2
    return 1
  fi
  hyprctl_accepted reload || return 1
  echo "steamvr-monitor-layout: reloaded Hyprland to restore the declared monitor modes"
}
