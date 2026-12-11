# The REAL SteamVR auto-launch registration activation runs, against a fixture Steam config dir.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  config=$BATS_TEST_TMPDIR/config
  mkdir -p "$config"
  managed=$BATS_TEST_TMPDIR/steamvr-autolaunch
  mkdir -p "$managed"
  manifest=$managed/wlx-team.wayvr.vrmanifest
  : >"$manifest"
}

register() {
  run bash -euo pipefail "$register_autolaunch" "$config" "$managed" "$manifest"
}

@test "adds the manifest beside SteamVR's own and turns on auto-launch" {
  echo '{"manifest_paths":["/steam/steamapps.vrmanifest"]}' >"$config/appconfig.json"

  register

  assert_success
  run jq -c .manifest_paths "$config/appconfig.json"
  assert_output "[\"/steam/steamapps.vrmanifest\",\"$manifest\"]"
  run jq .autolaunch "$config/vrappconfig/wlx-team.wayvr.vrappconfig"
  assert_output true
}

@test "registers the manifest once however often it runs" {
  echo '{"manifest_paths":[]}' >"$config/appconfig.json"

  register
  register

  run jq -c .manifest_paths "$config/appconfig.json"
  assert_output "[\"$manifest\"]"
}

@test "turns auto-launch back on and keeps SteamVR's other app settings" {
  echo '{"manifest_paths":[]}' >"$config/appconfig.json"
  mkdir -p "$config/vrappconfig"
  echo '{"autolaunch":false,"last_launch_time":"1796865273"}' >"$config/vrappconfig/wlx-team.wayvr.vrappconfig"

  register

  run jq -c . "$config/vrappconfig/wlx-team.wayvr.vrappconfig"
  assert_output '{"autolaunch":true,"last_launch_time":"1796865273"}'
}

@test "leaves an already registered config byte for byte" {
  printf '{\n   "manifest_paths" : [ "%s" ]\n}\n' "$manifest" >"$config/appconfig.json"
  before=$(cat "$config/appconfig.json")

  register

  assert_success
  assert_equal "$(cat "$config/appconfig.json")" "$before"
}

@test "skips until SteamVR has created its config" {
  register

  assert_success
  assert_output --partial "does not exist yet"
  [ ! -e "$config/vrappconfig" ]
}

@test "fails and leaves a corrupt appconfig.json alone" {
  echo 'not json' >"$config/appconfig.json"

  register

  assert_failure
  assert_output --partial "could not parse $config/appconfig.json"
  assert_equal "$(cat "$config/appconfig.json")" "not json"
}

@test "fails and leaves an empty appconfig.json alone without turning on auto-launch" {
  : >"$config/appconfig.json"

  register

  assert_failure
  assert_output --partial "could not parse $config/appconfig.json"
  [ ! -s "$config/appconfig.json" ]
  [ ! -e "$config/vrappconfig/wlx-team.wayvr.vrappconfig" ]
}

@test "fails and leaves a corrupt app settings file alone" {
  echo '{"manifest_paths":[]}' >"$config/appconfig.json"
  mkdir -p "$config/vrappconfig"
  echo 'not json' >"$config/vrappconfig/wlx-team.wayvr.vrappconfig"

  register

  assert_failure
  assert_output --partial "could not parse $config/vrappconfig/wlx-team.wayvr.vrappconfig"
  assert_equal "$(cat "$config/vrappconfig/wlx-team.wayvr.vrappconfig")" "not json"
}

@test "drops a manifest Nix no longer links, with its auto-launch setting, and keeps other apps' entries" {
  gone=$managed/addg.retired.vrmanifest
  echo "{\"manifest_paths\":[\"/steam/steamapps.vrmanifest\",\"$gone\"]}" >"$config/appconfig.json"
  mkdir -p "$config/vrappconfig"
  echo '{"autolaunch":true}' >"$config/vrappconfig/addg.retired.vrappconfig"

  register

  assert_success
  assert_output --partial "dropped $gone"
  run jq -c .manifest_paths "$config/appconfig.json"
  assert_output "[\"/steam/steamapps.vrmanifest\",\"$manifest\"]"
  [ ! -e "$config/vrappconfig/addg.retired.vrappconfig" ]
}

@test "keeps a missing manifest outside the folder Nix manages" {
  echo '{"manifest_paths":["/elsewhere/gone.vrmanifest"]}' >"$config/appconfig.json"

  register

  run jq -c .manifest_paths "$config/appconfig.json"
  assert_output "[\"/elsewhere/gone.vrmanifest\",\"$manifest\"]"
}

@test "registers every declared app" {
  echo '{"manifest_paths":[]}' >"$config/appconfig.json"
  second=$managed/addg.baballonia-session.vrmanifest
  : >"$second"

  run bash -euo pipefail "$register_autolaunch" "$config" "$managed" "$manifest" "$second"

  run jq -c .manifest_paths "$config/appconfig.json"
  assert_output "[\"$manifest\",\"$second\"]"
  run jq .autolaunch "$config/vrappconfig/addg.baballonia-session.vrappconfig"
  assert_output true
}

@test "drops the last app once none are declared" {
  rm "$manifest"
  echo "{\"manifest_paths\":[\"$manifest\"]}" >"$config/appconfig.json"

  run bash -euo pipefail "$register_autolaunch" "$config" "$managed"

  assert_success
  run jq -c .manifest_paths "$config/appconfig.json"
  assert_output "[]"
}

@test "stays quiet on a machine without SteamVR when nothing is declared" {
  run bash -euo pipefail "$register_autolaunch" "$config" "$managed"

  assert_success
  assert_output ""
}
