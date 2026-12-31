# The REAL screenshot command against a stand-in hyprctl and a grim that always fails (see ./script.nix).
#   $failingScreenshot  the command under test
#   $EVALS              every Lua chunk it sent Hyprland
#   $GRIM_RAN           exists once the capture was attempted

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
  export XDG_RUNTIME_DIR=$BATS_TEST_TMPDIR HOME=$BATS_TEST_TMPDIR
  export EVALS=$BATS_TEST_TMPDIR/evals GRIM_RAN=$BATS_TEST_TMPDIR/grim-ran
  : >"$EVALS"
}

@test "puts the window look back when the capture fails" {
  run "$failingScreenshot" -m output

  assert_failure
  assert [ -e "$GRIM_RAN" ]
  run tail -n 1 "$EVALS"
  assert_output --partial "hl.config(look_before_shot)"
}

@test "takes no shot and logs the reason when Hyprland rejects the capture look" {
  export EVAL_REPLY="error: unknown config key"

  run "$failingScreenshot" -m output

  assert_failure
  assert_output --partial "Hyprland rejected the screenshot look: error: unknown config key"
  assert [ ! -e "$GRIM_RAN" ]
}
