# shellcheck shell=bash
# niri backend: each monitor is "OUTPUT WIDTHxHEIGHT RATE"; restoring sets the size alone, which niri runs at its highest rate as the config does.

# niri also answers OutputWasMissing, which only queues the change for when the output connects.
niri_output_applied() {
  local reply
  if ! reply=$(niri msg --json output "$@" 2>&1) || [ "$reply" != '"Applied"' ]; then
    echo "steamvr-refresh-rates: niri msg output $* was not applied: $reply" >&2
    return 1
  fi
}

# niri takes a mode only at its exact rate (143.997, not 144), so pick the listed one nearest the rate asked for.
exact_mode() {
  local output=$1 size=$2 rate=$3
  niri msg --json outputs | jq -er --arg output "$output" --argjson width "${size%x*}" --argjson height "${size#*x}" --argjson millihertz "$((rate * 1000))" '
    [.[$output].modes[]? | select(.width == $width and .height == $height)]
    | if length == 0 then empty else min_by(.refresh_rate - $millihertz | fabs) end
    | "\(.width)x\(.height)@\(.refresh_rate / 1000)"'
}

# shellcheck disable=SC2154 # held: prepended by watcher.nix
vr_rates_held() { [ -e "$held" ]; }

apply_vr_rates() {
  local monitor output size rate mode
  touch "$held"
  # shellcheck disable=SC2154 # monitors: set by watcher.sh
  for monitor in "${monitors[@]}"; do
    read -r output size rate <<<"$monitor"
    if ! mode=$(exact_mode "$output" "$size" "$rate"); then
      echo "steamvr-refresh-rates: found no $size mode for $output in niri's outputs — leaving it as it is" >&2
      continue
    fi
    if niri_output_applied "$output" mode "$mode"; then
      echo "steamvr-refresh-rates: SteamVR started — set $output to $mode"
    fi
  done
}

# Cleared before restoring; put back if that fails, so the next start retries.
restore_modes() {
  local monitor output size _ status=0
  rm -f "$held"
  for monitor in "${monitors[@]}"; do
    read -r output size _ <<<"$monitor"
    if niri_output_applied "$output" mode "$size"; then
      echo "steamvr-refresh-rates: set $output back to $size at its highest rate"
    else
      status=1
    fi
  done
  if [ "$status" -ne 0 ]; then touch "$held"; fi
  return "$status"
}
