# The REAL pause/resume script against a stand-in systemctl (see ./script.nix).
#   $ACTIVE        the user manager's active units, one per line
#   $PENDING_JOBS  queued jobs, one `ID UNIT TYPE STATE` per line
#   $JOBS_LOG      every start and stop the script asked for, in order

setup() {
  bats_require_minimum_version 1.5.0
  bats_load_library bats-support
  bats_load_library bats-assert

  export XDG_RUNTIME_DIR=$BATS_TEST_TMPDIR
  export ACTIVE=$BATS_TEST_TMPDIR/active PENDING_JOBS=$BATS_TEST_TMPDIR/pending JOBS_LOG=$BATS_TEST_TMPDIR/jobs
  : >"$ACTIVE"
  : >"$PENDING_JOBS"
  : >"$JOBS_LOG"
}

expect_jobs() {
  assert_equal "$(cat "$JOBS_LOG")" "$(printf '%s\n' "$@")"
}

@test "turns a monitor's night light off for a game and back on after" {
  echo wlsunset@DP-3.service >"$ACTIVE"
  run "$pause" pause DP-3
  assert_success
  run "$pause" resume DP-3
  assert_success
  expect_jobs "stop wlsunset@DP-3.service" "start wlsunset@DP-3.service"
}

@test "leaves a night light turned off by hand off after the game" {
  run "$pause" pause DP-3
  assert_success
  run "$pause" resume DP-3
  assert_success
  expect_jobs ""
}

@test "leaves the night light off when the game left because its monitor is going away" {
  echo wlsunset@DP-3.service >"$ACTIVE"
  run "$pause" pause DP-3
  echo "42 output@DP-3.target stop waiting" >"$PENDING_JOBS"
  run "$pause" resume DP-3
  assert_success
  expect_jobs "stop wlsunset@DP-3.service"
}

@test "keeps each monitor's pause apart" {
  printf '%s\n' wlsunset@DP-2.service wlsunset@DP-3.service >"$ACTIVE"
  run "$pause" pause DP-3
  run "$pause" resume DP-2
  assert_success
  expect_jobs "stop wlsunset@DP-3.service"
}

@test "rejects an unknown action with usage" {
  run "$pause" toggle DP-3
  assert_failure 2
  assert_output --partial "usage: night-light-pause pause|resume <monitor>"
  expect_jobs ""
}
