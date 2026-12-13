# The REAL ../session-watcher.sh against stand-ins (see ./script.nix).
#   $OPENED    files opened in SteamVR's bin/linux64, one per line
#   $LAUNCHED  processes that start once the watch is up, for $RUNS_FOR seconds
#   $RUNNING   the processes running now, one name per line
#   $COMMANDS  every systemctl start or stop the watcher sent, one per line
#   $ACTIVE    the target, while started
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  export XDG_CONFIG_HOME=$BATS_TEST_TMPDIR/config
  export EXPECTED_BIN=$BATS_TEST_TMPDIR/SteamVR/bin/linux64
  export OPENED=$BATS_TEST_TMPDIR/opened RUNNING=$BATS_TEST_TMPDIR/running
  export COMMANDS=$BATS_TEST_TMPDIR/commands ACTIVE=$BATS_TEST_TMPDIR/active
  export RUNS_FOR=1
  mkdir -p "$XDG_CONFIG_HOME/openvr"
  printf '{"runtime": ["%s"]}\n' "$BATS_TEST_TMPDIR/SteamVR" >"$XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"
  : >"$OPENED"
  : >"$RUNNING"
  : >"$COMMANDS"
  : >"$ACTIVE"
}

opens() { printf '%s\n' "$@" >>"$OPENED"; }

watch() {
  run -1 bash -euo pipefail "$session_watcher" steamvr-session.target
}

@test "starts the target when vrserver starts and stops it once SteamVR has exited" {
  export LAUNCHED="vrserver vrcompositor"
  opens vrclient.so vrserver

  watch

  assert_equal "$(cat "$COMMANDS")" "stop steamvr-session.target
start steamvr-session.target
stop steamvr-session.target"
}

@test "keeps the target active while SteamVR runs" {
  export LAUNCHED=vrserver RUNS_FOR=2
  opens vrserver
  (
    sleep 1.5
    cp "$ACTIVE" "$BATS_TEST_TMPDIR/seen"
  ) &

  watch

  assert_equal "$(cat "$BATS_TEST_TMPDIR/seen")" steamvr-session.target
  assert_equal "$(cat "$ACTIVE")" ""
}

@test "keeps the session when pgrep misses a vrserver that is still starting" {
  export LAUNCHED=vrserver RUNS_FOR=4 PGREP_MISS_ONCE=$ACTIVE
  opens vrserver

  watch

  assert_output --partial "SteamVR reappeared"
  assert_equal "$(grep -c '^start' "$COMMANDS")" 1
}

@test "ignores vrserver opens queued while it waited for SteamVR to exit, and logs them" {
  export LAUNCHED=vrserver
  opens vrserver vrserver vrserver

  watch

  assert_equal "$(grep -c '^start' "$COMMANDS")" 1
  refute_output --partial "no vrserver process appeared"
  assert_output --partial "<4>steamvr-session: ignored 2 vrserver opens queued during the session"
}

@test "logs what ended the wait for SteamVR and what pgrep saw then" {
  export LAUNCHED=vrserver
  opens vrserver

  watch

  assert_output --partial "steamvr-session: SteamVR looked gone after pidwait -x vrserver returning 0; pgrep -a -x vrserver: status 1; pgrep -a -x vrcompositor: status 1 — stopping steamvr-session.target"
}

@test "joins a session already running as it starts, and stops the target once SteamVR exits" {
  echo vrcompositor >"$RUNNING"
  (
    sleep 1
    : >"$RUNNING"
  ) &

  watch

  assert_output --partial "SteamVR was already running"
  assert_equal "$(cat "$COMMANDS")" "start steamvr-session.target
stop steamvr-session.target"
}

@test "stops a target left active by a previous watcher when SteamVR is not running" {
  echo steamvr-session.target >"$ACTIVE"

  watch

  assert_equal "$(cat "$COMMANDS")" "stop steamvr-session.target"
  assert_equal "$(cat "$ACTIVE")" ""
}

@test "does not start the target when vrserver is opened but never runs" {
  opens vrserver

  watch

  assert_equal "$(grep -c '^start' "$COMMANDS")" 0
  assert_output --partial "vrserver was opened but no vrserver process appeared"
}

@test "does not start the target when SteamVR opens its other files" {
  export LAUNCHED=vrcompositor
  opens vrcompositor vrclient.so

  watch

  assert_equal "$(grep -c '^start' "$COMMANDS")" 0
}

@test "reports a target systemd would not start, and keeps watching" {
  export LAUNCHED=vrserver SYSTEMCTL_FAIL=1
  opens vrserver

  watch

  assert_output --partial "could not start steamvr-session.target"
  assert_output --partial "stopped watching"
}

@test "fails without touching the target when SteamVR's directory cannot be watched" {
  export EXPECTED_BIN=/elsewhere

  watch

  assert_output --partial "inotifywait: Couldn't watch"
  assert_output --partial "could not watch $BATS_TEST_TMPDIR/SteamVR/bin/linux64"
  assert_equal "$(cat "$COMMANDS")" ""
}

@test "fails with the path it read when no SteamVR runtime is registered" {
  rm "$XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"

  watch

  assert_output --partial "no SteamVR runtime registered in $XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"
  assert_equal "$(cat "$COMMANDS")" ""
}
