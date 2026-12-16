# The REAL merge, as activation runs it: settings file, declared JSON, state file, message label. Fixtures are SteamVR's, the first app to use it.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert
bats_load_library bats-file

setup() {
  settings=$BATS_TEST_TMPDIR/steamvr.vrsettings
  declared=$BATS_TEST_TMPDIR/declared.json
  state=$BATS_TEST_TMPDIR/state/applied.json
}

merge() {
  run bash -euo pipefail "$merge" "$settings" "$declared" "$state" test-settings
}

setting() {
  jq -c "$1" "$settings"
}

@test "writes a declared setting into the app's file and keeps the app's own" {
  echo '{"steamvr": {"mirrorViewGeometry": "0 0 1080 600"}, "dashboard": {"theaterScreenSize": 2}}' >"$settings"
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"

  merge

  assert_success
  assert_equal "$(setting .dashboard)" '{"theaterScreenSize":2,"enableLTCReflections":false}'
  assert_equal "$(setting .steamvr.mirrorViewGeometry)" '"0 0 1080 600"'
}

@test "overwrites a key the app changed back" {
  echo '{"dashboard": {"enableLTCReflections": true}}' >"$settings"
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"

  merge

  assert_success
  assert_equal "$(setting .dashboard.enableLTCReflections)" false
}

@test "deletes a setting removed from Nix, and its section once empty" {
  echo '{"dashboard": {"enableLTCReflections": false}, "steamvr": {"supersampleScale": 1.2}}' >"$settings"
  echo '{"dashboard": {"enableLTCReflections": false}, "steamvr": {"supersampleScale": 1.2}}' >"$declared"
  merge
  echo '{"steamvr": {"supersampleScale": 1.2}}' >"$declared"

  merge

  assert_success
  assert_equal "$(setting .)" '{"steamvr":{"supersampleScale":1.2}}'
}

@test "keeps a section that still holds the app's own keys after a removal" {
  echo '{"dashboard": {"enableLTCReflections": false, "theaterScreenSize": 2}}' >"$settings"
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"
  merge
  echo '{}' >"$declared"

  merge

  assert_success
  assert_equal "$(setting .)" '{"dashboard":{"theaterScreenSize":2}}'
}

@test "never deletes a key Nix did not set before" {
  echo '{"dashboard": {"theaterScreenSize": 2}}' >"$settings"
  echo '{}' >"$declared"

  merge

  assert_success
  assert_equal "$(setting .)" '{"dashboard":{"theaterScreenSize":2}}'
}

@test "leaves an unparseable settings file untouched and fails" {
  printf '{"dashboard": ' >"$settings"
  cp "$settings" "$BATS_TEST_TMPDIR/before"
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"

  merge

  assert_failure
  assert_output --partial "could not parse $settings"
  assert_files_equal "$settings" "$BATS_TEST_TMPDIR/before"
  assert_file_not_exists "$state"
}

@test "skips a machine where the app has never run" {
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"

  merge

  assert_success
  assert_file_not_exists "$settings"
  assert_file_not_exists "$state"
}

@test "deletes a setting dropped since a run whose declared file was read-only, as Nix store files are" {
  echo '{"dashboard": {"enableLTCReflections": false, "theaterScreenSize": 2}}' >"$settings"
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"
  chmod 444 "$declared"
  merge
  assert_success
  rm -f "$declared"
  echo '{}' >"$declared"
  chmod 444 "$declared"

  merge

  assert_success
  assert_equal "$(setting .dashboard)" '{"theaterScreenSize":2}'
  assert_equal "$(cat "$state")" '{}'
}

@test "replaces a read-only state file an older version of the merge left" {
  echo '{"dashboard": {"enableLTCReflections": false, "theaterScreenSize": 2}}' >"$settings"
  mkdir -p "$(dirname "$state")"
  echo '{"dashboard": {"theaterScreenSize": 2}}' >"$state"
  chmod 444 "$state"
  echo '{"dashboard": {"enableLTCReflections": false}}' >"$declared"

  merge

  assert_success
  assert_equal "$(setting .dashboard)" '{"enableLTCReflections":false}'
  assert_equal "$(jq -c . "$state")" '{"dashboard":{"enableLTCReflections":false}}'
}
