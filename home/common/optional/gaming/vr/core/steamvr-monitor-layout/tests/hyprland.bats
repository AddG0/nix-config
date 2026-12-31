# The REAL steamvr-monitor-layout with the Hyprland backend, against stand-ins (see ./script.nix and ./_common.bash).

setup() {
  load "$common"
  held=$XDG_RUNTIME_DIR/steamvr-monitor-layout.lua
  main=$BATS_TEST_TMPDIR/DP-3-at-vr-layout.lua
  left=$BATS_TEST_TMPDIR/DP-2-at-vr-layout.lua
  printf 'hl.monitor({ output = "DP-3", mode = "3840x2160@144.0", sdr_max_luminance = 203 })\n' >"$main"
  printf 'hl.monitor({ output = "DP-2", mode = "3840x2160@120.0" })\n' >"$left"
  : >"$held"
}

@test "apply fills the fragment with every monitor's VR-layout rule before its reload" {
  run "$hyprland_layout" apply "$main" "$left"

  assert_success
  assert_equal "$(cat "$held")" "$(cat "$main" "$left")"
  assert_equal "$(cat "$HELD_COMMANDS")" reload
  assert_output --partial "reloaded Hyprland with the VR layout"
}

@test "restore empties the fragment before the reload SDR game mode reacts to" {
  cat "$main" >"$held"

  run "$hyprland_layout" restore "$main"

  assert_success
  assert_file_empty "$held"
  assert_equal "$(cat "$COMMANDS")" reload
  assert_equal "$(cat "$HELD_COMMANDS")" ""
}

@test "apply leaves the monitors alone once SteamVR's compositor runs, since the headset is already leased" {
  echo vrcompositor >"$RUNNING"

  run "$hyprland_layout" apply "$main"

  assert_success
  assert_file_empty "$held"
  assert_equal "$(cat "$COMMANDS")" ""
  assert_output --partial "SteamVR's compositor is already running"
}

@test "apply keeps the fragment when Hyprland rejects its reload, so the session's restore still runs" {
  export HYPRCTL_REPLY="invalid syntax"

  run "$hyprland_layout" apply "$main" "$left"

  assert_success
  assert_equal "$(cat "$held")" "$(cat "$main" "$left")"
  assert_output --partial "hyprctl reload was rejected: invalid syntax"
  refute_output --partial "reloaded Hyprland with the VR layout"
}

@test "apply leaves the monitors alone and says so when the fragment cannot be written" {
  rm "$held"
  mkdir "$held"

  run "$hyprland_layout" apply "$main"

  assert_success
  assert_equal "$(cat "$COMMANDS")" ""
  assert_output --partial "could not write the VR layout to $held"
}

@test "restore fails but leaves an empty fragment when its reload is rejected, so Hyprland's next reload restores" {
  cat "$main" >"$held"
  export HYPRCTL_REPLY=busy

  run "$hyprland_layout" restore "$main"

  assert_failure
  assert_file_empty "$held"
  assert_output --partial "hyprctl reload was rejected: busy"
}

@test "rejects an unknown action" {
  run "$hyprland_layout" hold "$main"

  assert_failure 2
  assert_output --partial "usage: steamvr-monitor-layout apply|restore"
}
