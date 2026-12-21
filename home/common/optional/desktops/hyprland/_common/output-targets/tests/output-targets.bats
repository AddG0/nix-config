# The REAL watcher against stand-in socat, hyprctl and systemctl (see ./script.nix).
#   $EVENTS    Hyprland events the watcher reads, one per line; `@monitors JSON` / `@clients JSON` lines change Hyprland's state between them
#   $MONITORS  what `hyprctl -j monitors` answers
#   $CLIENTS   what `hyprctl -j clients` answers
#   $ACTIVE    the user manager's active units, one per line
#   $JOBS_LOG  every start and stop the watcher asked for, in order

setup() {
  bats_require_minimum_version 1.5.0
  bats_load_library bats-support
  bats_load_library bats-assert

  export XDG_RUNTIME_DIR=$BATS_TEST_TMPDIR HYPRLAND_INSTANCE_SIGNATURE=test
  export EVENTS=$BATS_TEST_TMPDIR/events MONITORS=$BATS_TEST_TMPDIR/monitors CLIENTS=$BATS_TEST_TMPDIR/clients
  export ACTIVE=$BATS_TEST_TMPDIR/active JOBS_LOG=$BATS_TEST_TMPDIR/jobs
  : >"$EVENTS"
  : >"$ACTIVE"
  : >"$JOBS_LOG"
  echo '[]' >"$CLIENTS"
  two_monitors >"$MONITORS"
}

# DP-2 shows workspace 2, DP-3 workspace 1.
two_monitors() {
  echo '[{"id":1,"name":"DP-2","activeWorkspace":{"id":2},"disabled":false},{"id":2,"name":"DP-3","activeWorkspace":{"id":1},"disabled":false}]'
}

# game MONITOR_ID WORKSPACE [TAGS]
game() {
  printf '[{"address":"0xgame","monitor":%s,"workspace":{"id":%s},"tags":%s}]' "$1" "$2" "${3:-[\"game*\"]}"
}

watch() {
  run "$watcher"
  assert_failure 1
  assert_output --partial "Hyprland event socket $XDG_RUNTIME_DIR/hypr/test/.socket2.sock closed"
}

expect_jobs() {
  assert_equal "$(cat "$JOBS_LOG")" "$(printf '%s\n' "$@")"
}

expect_active() {
  assert_equal "$(sort "$ACTIVE")" "$(printf '%s\n' "$@" | sort)"
}

@test "starts an output target for each monitor Hyprland shows" {
  watch
  expect_active output@DP-2.target output@DP-3.target
}

@test "starts no output target for a disabled monitor" {
  echo '[{"id":1,"name":"DP-2","activeWorkspace":{"id":2},"disabled":true},{"id":2,"name":"DP-3","activeWorkspace":{"id":1},"disabled":false}]' >"$MONITORS"
  watch
  expect_active output@DP-3.target
}

@test "starts game-on-output for the monitor showing a game, after its output target" {
  game 2 1 >"$CLIENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target game-on-output@DP-3.target
  assert_equal "$(tail -n1 "$JOBS_LOG")" "start game-on-output@DP-3.target"
}

@test "counts a window tagged game by hand" {
  game 2 1 '["game"]' >"$CLIENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target game-on-output@DP-3.target
}

@test "ignores a game on a workspace its monitor isn't showing" {
  game 2 4 >"$CLIENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target
}

@test "ignores a window that isn't a game" {
  game 2 1 '[]' >"$CLIENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target
}

@test "stops game-on-output once the game closes" {
  game 2 1 >"$CLIENTS"
  {
    echo '@clients []'
    echo 'closewindow>>game'
  } >"$EVENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target
  assert_equal "$(tail -n1 "$JOBS_LOG")" "stop game-on-output@DP-3.target"
}

@test "starts game-on-output when a game moves onto a monitor" {
  {
    echo "@clients $(game 1 2)"
    echo 'movewindowv2>>game,2,2'
  } >"$EVENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target game-on-output@DP-2.target
}

@test "stops the output target of a monitor that goes away" {
  {
    echo '@monitors [{"id":2,"name":"DP-3","activeWorkspace":{"id":1},"disabled":false}]'
    echo 'monitorremoved>>DP-2'
  } >"$EVENTS"
  watch
  expect_active output@DP-3.target
}

@test "waits for a relevant event before reconciling again" {
  {
    echo "@clients $(game 2 1)"
    echo 'windowtitlev2>>game,Overwatch'
  } >"$EVENTS"
  watch
  expect_active output@DP-2.target output@DP-3.target
}

@test "restarted, it leaves targets that still hold alone and stops stale ones" {
  printf '%s\n' output@DP-2.target output@DP-3.target game-on-output@DP-2.target >"$ACTIVE"
  watch
  expect_jobs "stop game-on-output@DP-2.target"
  expect_active output@DP-2.target output@DP-3.target
}

@test "leaves the targets alone when Hyprland can't be queried" {
  printf '%s\n' output@DP-2.target >"$ACTIVE"
  HYPRCTL_FAIL=1 watch
  assert_output --partial "querying Hyprland's monitors and clients failed"
  expect_jobs ""
  expect_active output@DP-2.target
}
