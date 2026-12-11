# The REAL session script the baballonia service runs, with Baballonia and SteamVR's vrserver faked.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  bin=$BATS_TEST_TMPDIR/bin
  mkdir -p "$bin"
  PATH=$bin:$PATH
}

# fake <command> <script body>; output goes nowhere, or a fake left running would hold bats' capture open.
fake() {
  # The sandbox has no /usr/bin/env, so the fake names this bash directly.
  printf '#!%s\nexec >/dev/null 2>&1\n%s\n' "$BASH" "$2" >"$bin/$1"
  chmod +x "$bin/$1"
}

session() {
  run timeout 5 bash -euo pipefail "$session"
}

@test "returns when SteamVR exits while Baballonia is still running" {
  fake baballonia "sleep 30"
  fake pidwait "sleep 0.2"

  session

  assert_success
  assert_output --partial "SteamVR exited; stopping Baballonia"
}

@test "returns when Baballonia exits on its own while SteamVR keeps running" {
  fake baballonia "sleep 0.2"
  fake pidwait "sleep 30"

  session

  assert_success
  assert_output --partial "Baballonia exited"
}

@test "fails with Baballonia's status when it crashes, so the unit shows as failed" {
  fake baballonia "exit 3"
  fake pidwait "sleep 30"

  session

  assert_failure 3
  assert_output --partial "Baballonia exited (status 3)"
}
