# shellcheck shell=bash
# niri backend: each monitor is "OUTPUT WIDTHxHEIGHT VR_RATE VR_SCALE VR_X Y RATE SCALE X"; only what differs is sent, and restoring a mode sets the size alone, which niri runs at its highest rate as the config does.

# niri also answers OutputWasMissing, which only queues the change for when the output connects.
niri_output_applied() {
  local reply
  if ! reply=$(niri msg --json output "$@" 2>&1) || [ "$reply" != '"Applied"' ]; then
    echo "steamvr-monitor-layout: niri msg output $* was not applied: $reply" >&2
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

# shellcheck disable=SC2154 # held: prepended by layout.nix
vr_layout_held() { [ -e "$held" ]; }

apply_vr_layout() {
  local monitor output size vr_rate vr_scale vr_x y rate scale x mode
  touch "$held"
  # shellcheck disable=SC2154 # monitors: set by layout.sh
  for monitor in "${monitors[@]}"; do
    read -r output size vr_rate vr_scale vr_x y rate scale x <<<"$monitor"
    if [ "$vr_rate" != "$rate" ]; then
      if ! mode=$(exact_mode "$output" "$size" "$vr_rate"); then
        echo "steamvr-monitor-layout: found no $size mode for $output in niri's outputs — leaving its mode as it is" >&2
      elif niri_output_applied "$output" mode "$mode"; then
        echo "steamvr-monitor-layout: SteamVR started — set $output to $mode"
      fi
    fi
    if [ "$vr_scale" != "$scale" ] && niri_output_applied "$output" scale "$vr_scale"; then
      echo "steamvr-monitor-layout: SteamVR started — set $output to scale $vr_scale"
    fi
    if [ "$vr_x" != "$x" ] && niri_output_applied "$output" position set "$vr_x" "$y"; then
      echo "steamvr-monitor-layout: SteamVR started — moved $output to $vr_x,$y"
    fi
  done
}

# Cleared before restoring; put back if that fails, so the next start retries.
# Positions first: a monitor scaled back to full width would overlap its still-shifted neighbour.
restore_modes() {
  local monitor output size vr_rate vr_scale vr_x y rate scale x status=0
  rm -f "$held"
  for monitor in "${monitors[@]}"; do
    read -r output size vr_rate vr_scale vr_x y rate scale x <<<"$monitor"
    if [ "$vr_x" != "$x" ]; then
      niri_output_applied "$output" position set "$x" "$y" || status=1
    fi
  done
  for monitor in "${monitors[@]}"; do
    read -r output size vr_rate vr_scale vr_x y rate scale x <<<"$monitor"
    if [ "$vr_scale" != "$scale" ]; then
      niri_output_applied "$output" scale "$scale" || status=1
    fi
    if [ "$vr_rate" != "$rate" ]; then
      if niri_output_applied "$output" mode "$size"; then
        echo "steamvr-monitor-layout: set $output back to $size at its highest rate"
      else
        status=1
      fi
    fi
  done
  if [ "$status" -ne 0 ]; then touch "$held"; fi
  return "$status"
}
