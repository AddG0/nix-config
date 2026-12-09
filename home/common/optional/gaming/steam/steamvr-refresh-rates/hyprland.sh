# shellcheck shell=bash
# Hyprland backend: each monitor is a Hyprland monitor line at its VR rate; a reload restores the declared modes.

# hyprctl exits 0 when Hyprland rejects a command, so the reply is the only signal.
hyprctl_accepted() {
  local reply
  reply=$(hyprctl "$@" 2>&1) || true
  if [ "$reply" != ok ]; then
    echo "steamvr-refresh-rates: hyprctl $* was rejected: $reply" >&2
    return 1
  fi
}

apply_vr_rates() {
  local rule
  # shellcheck disable=SC2154 # monitors: set by watcher.sh
  for rule in "${monitors[@]}"; do
    if hyprctl_accepted keyword monitor "$rule"; then
      echo "steamvr-refresh-rates: SteamVR started — applied $rule"
    fi
  done
  # The lines reset a monitor SDR game mode had in sRGB, so it has to look again.
  hyprctl_accepted dispatch event sdr-game-mode || true
}

restore_modes() {
  hyprctl_accepted reload || return 1
  echo "steamvr-refresh-rates: reloaded Hyprland to restore the declared monitor modes"
}
