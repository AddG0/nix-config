# The REAL screenshot command (see ./script.nix) refuses to start while another capture holds its lock.
#   $screenshot  the command under test

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
  export XDG_RUNTIME_DIR=$BATS_TEST_TMPDIR
}

@test "a second press exits quietly while a capture is open" {
  exec 8>"$XDG_RUNTIME_DIR/screenshot.lock"
  flock -n 8

  run "$screenshot" -m output

  assert_success
}

@test "a press with no capture open goes on to talk to Hyprland" {
  # The sandbox has no Hyprland, so getting past the lock shows up as hyprctl failing.
  run "$screenshot" -m output

  assert_failure
}
