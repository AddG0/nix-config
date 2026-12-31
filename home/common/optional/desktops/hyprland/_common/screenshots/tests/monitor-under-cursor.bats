# The REAL monitor-under-cursor.jq (see ./script.nix) over a hyprctl batch reply: cursorpos, then monitors.
#   $monitorUnderCursor  the filter under test

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
}

# monitor NAME X Y SCALE TRANSFORM FOCUSED: a 3840x2160 panel at that layout position.
monitor() {
  printf '{"name":"%s","x":%s,"y":%s,"width":3840,"height":2160,"scale":%s,"transform":%s,"focused":%s}' "$@"
}

# reply CURSOR_X CURSOR_Y MONITOR...: the batch reply the script reads, as hyprctl prints it.
reply() {
  local x=$1 y=$2 monitors
  shift 2
  monitors=$(
    IFS=,
    echo "[$*]"
  )
  cat <<EOF
{"x": $x, "y": $y}
$monitors
EOF
}

picked() {
  jq -sr -f "$monitorUnderCursor" | jq -r .name
}

landscape=$(monitor DP-3 0 0 1.0 0 true)
# Rotated 270° at scale 1.2: 1800 wide and 3200 tall in the layout.
portrait=$(monitor HDMI-A-1 3840 -732 1.2 3 false)

@test "picks the landscape monitor under the cursor" {
  run picked < <(reply 100 100 "$landscape" "$portrait")
  assert_success
  assert_output DP-3
}

@test "picks a rotated monitor when the cursor is below its unrotated height" {
  run picked < <(reply 4000 2000 "$landscape" "$portrait")
  assert_success
  assert_output HDMI-A-1
}

@test "falls back to the focused monitor when the cursor is on no monitor" {
  run picked < <(reply 6000 2000 "$landscape" "$portrait")
  assert_success
  assert_output DP-3
}
