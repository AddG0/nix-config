# The REAL SteamVR driver registration activation runs, against a fixture openvrpaths.vrpath.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  registry=$BATS_TEST_TMPDIR/openvrpaths.vrpath
  managed=$BATS_TEST_TMPDIR/steamvr-drivers
  driver=$managed/beyond_gaze
  mkdir -p "$driver"
}

register() {
  run bash -euo pipefail "$register_driver" "$registry" "$managed" "$driver"
}

@test "adds the driver beside the ones Steam registered and keeps the rest of the registry" {
  echo '{"external_drivers":["/steam/Bigscreen Beyond Driver"],"runtime":["/steam/SteamVR"],"version":1}' >"$registry"

  register

  assert_success
  run jq -c . "$registry"
  assert_output "{\"external_drivers\":[\"/steam/Bigscreen Beyond Driver\",\"$driver\"],\"runtime\":[\"/steam/SteamVR\"],\"version\":1}"
}

@test "registers the driver once however often it runs" {
  echo '{"version":1}' >"$registry"

  register
  register

  run jq -c .external_drivers "$registry"
  assert_output "[\"$driver\"]"
}

@test "leaves an already registered registry byte for byte" {
  printf '{\n\t"external_drivers" : \n\t[\n\t\t"%s"\n\t],\n\t"version" : 1\n}\n' "$driver" >"$registry"
  before=$(cat "$registry")

  register

  assert_success
  assert_equal "$(cat "$registry")" "$before"
}

@test "skips until SteamVR has created its registry" {
  register

  assert_success
  assert_output --partial "does not exist yet"
  [ ! -e "$registry" ]
}

@test "fails and leaves a corrupt registry alone" {
  echo 'not json' >"$registry"

  register

  assert_failure
  assert_output --partial "could not parse $registry"
  assert_equal "$(cat "$registry")" "not json"
}

@test "fails and leaves an empty registry alone" {
  : >"$registry"

  register

  assert_failure
  assert_output --partial "could not parse $registry"
  [ ! -s "$registry" ]
}

@test "drops a driver Nix no longer links and keeps Steam's" {
  echo "{\"external_drivers\":[\"/steam/Bigscreen Beyond Driver\",\"$managed/retired\"]}" >"$registry"

  register

  assert_success
  assert_output --partial "dropped $managed/retired"
  run jq -c .external_drivers "$registry"
  assert_output "[\"/steam/Bigscreen Beyond Driver\",\"$driver\"]"
}

@test "drops the last driver once none are declared" {
  rmdir "$driver"
  echo "{\"external_drivers\":[\"$driver\"]}" >"$registry"

  run bash -euo pipefail "$register_driver" "$registry" "$managed"

  assert_success
  run jq -c .external_drivers "$registry"
  assert_output "[]"
}
