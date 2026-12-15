# The REAL capture-state.jq (see ./script.nix) over a hyprctl batch reply: cursorpos, six getoptions, then monitors.
#   $captureState  the filter under test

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
{"option": "cursor:no_hardware_cursors", "int": 2, "set": true }
{"option": "general:col.active_border", "custom": "66cdd6f4 3389b4fa 90deg", "set": true }
{"option": "decoration:shadow:color", "custom": "99000000 0deg", "set": true }
{"option": "general:col.inactive_border", "custom": "dcdd6f4 0deg", "set": true }
{"option": "decoration:shadow:color_inactive", "custom": "26000000 0deg", "set": true }
{"option": "animations:enabled", "int": 1, "set": true }
$monitors
EOF
}

# The monitor name in the TSV row's last column.
picked() {
  jq -sr -f "$captureState" | cut -f9 | jq -r .name
}

# The border and shadow colours, active then inactive.
colours() {
  jq -sr -f "$captureState" | cut -f4-7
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

@test "prefixes colours with 0x so keyword can parse them back" {
  run colours < <(reply 100 100 "$landscape" "$portrait")
  assert_success
  assert_output "$(printf '0x66cdd6f4 0x3389b4fa 90deg\t0x99000000\t0xdcdd6f4 0deg\t0x26000000')"
}
