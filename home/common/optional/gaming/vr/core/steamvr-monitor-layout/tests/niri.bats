# The REAL steamvr-monitor-layout with the niri backend, against stand-ins (see ./script.nix and ./_common.bash).
#   $NIRI_OUTPUTS   what `niri msg --json outputs` lists

setup() {
  load "$common"
  held=$XDG_RUNTIME_DIR/steamvr-monitor-layout.held
  export NIRI_OUTPUTS=$BATS_TEST_TMPDIR/outputs
  outputs_with_modes '[3840, 2160, 239990], [3840, 2160, 143997], [3840, 2160, 60000], [1920, 1080, 144000]'
}

# outputs_with_modes '[WIDTH, HEIGHT, MILLIHERTZ], …' — the modes DP-3 and DP-2 list.
outputs_with_modes() {
  jq -n "{modes: [[$1][] | {width: .[0], height: .[1], refresh_rate: .[2]}]} as \$output | {\"DP-3\": \$output, \"DP-2\": \$output}" >"$NIRI_OUTPUTS"
}

# A session: apply, then restore, as the layout unit's start and stop run them.
session() {
  "$niri_layout" apply "$@"
  "$niri_layout" restore "$@"
}

# OUTPUT SIZE VR_RATE VR_SCALE VR_X Y RATE SCALE X, as ../default.nix writes them; this one only changes rate.
main="DP-3 3840x2160 144 1 3840 0 240 1 3840"

@test "sets a monitor to its listed mode nearest the VR rate, and back to its size on restore" {
  run session "$main"

  assert_success
  assert_equal "$(cat "$COMMANDS")" "output DP-3 mode 3840x2160@143.997
output DP-3 mode 3840x2160"
  assert_equal "$(cat "$HELD_COMMANDS")" "output DP-3 mode 3840x2160@143.997"
  assert_file_not_exists "$held"
}

@test "leaves a monitor alone when niri lists no mode at its size" {
  outputs_with_modes '[2560, 1440, 143912]'

  run "$niri_layout" apply "$main"

  assert_output --partial "found no 3840x2160 mode for DP-3 in niri's outputs"
  assert_equal "$(cat "$COMMANDS")" ""
}

@test "keeps the held marker when niri does not apply the restore, so the next login retries" {
  touch "$held"
  export NIRI_REPLY='"OutputWasMissing"'

  run "$niri_layout" restore "$main"

  assert_failure
  assert_output --partial 'niri msg output DP-3 mode 3840x2160 was not applied: "OutputWasMissing"'
  assert_file_exists "$held"
}

@test "still tries every monitor, applying and restoring, when niri does not apply a request" {
  export NIRI_REPLY='"OutputWasMissing"'

  run session "$main" "DP-2 3840x2160 144 1 0 0 240 1 0"

  assert_equal "$(wc -l <"$COMMANDS")" 4
  refute_output --partial "SteamVR started — set"
  assert_file_exists "$held"
}

@test "scales a monitor and moves the one right of it for SteamVR, and puts positions back before scales after" {
  run session "DP-2 3840x2160 144 2 0 0 240 1 0" "DP-3 3840x2160 144 2 1920 0 240 1 3840"

  assert_success
  assert_equal "$(cat "$HELD_COMMANDS")" "output DP-2 mode 3840x2160@143.997
output DP-2 scale 2
output DP-3 mode 3840x2160@143.997
output DP-3 scale 2
output DP-3 position set 1920 0"
  assert_equal "$(grep -vxF -f "$HELD_COMMANDS" "$COMMANDS")" "output DP-3 position set 3840 0
output DP-2 scale 1
output DP-2 mode 3840x2160
output DP-3 scale 1
output DP-3 mode 3840x2160"
  assert_file_not_exists "$held"
}

@test "only moves a monitor whose rate and scale stay the same" {
  run session "HDMI-A-1 3840x2160 120 1.200000 3840 -732 120 1.200000 7680"

  assert_equal "$(cat "$COMMANDS")" "output HDMI-A-1 position set 3840 -732
output HDMI-A-1 position set 7680 -732"
}
