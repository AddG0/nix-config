# The REAL watcher with the Hyprland backend, against stand-ins (see ./script.nix and ./_common.bash).
#   $COMMANDS       every hyprctl command the watcher sent, one per line
#   $HELD_COMMANDS  the ones sent while the fragment held VR layout

setup() {
  load "$common"
  held=$XDG_RUNTIME_DIR/steamvr-refresh-rates.conf
  main=$BATS_TEST_TMPDIR/DP-3-at-vr-layout.conf
  left=$BATS_TEST_TMPDIR/DP-2-at-vr-layout.conf
  printf 'monitorv2 {\n  output=DP-3\n  mode=3840x2160@144.0\n  sdr_max_luminance=203\n}\n' >"$main"
  printf 'monitorv2 {\n  output=DP-2\n  mode=3840x2160@120.0\n}\n' >"$left"
}

@test "reloads with every monitor's VR-layout block when vrserver starts, and with an empty fragment once SteamVR has exited" {
  export LAUNCHED="vrserver vrcompositor"
  opens vrclient.so vrserver

  run -1 "$hyprland_watcher" "$main" "$left"

  assert_equal "$(cat "$COMMANDS")" "reload
reload"
  assert_file_empty "$held"
}

@test "holds every monitor's VR-layout block in the fragment while SteamVR runs" {
  export LAUNCHED=vrserver RUNS_FOR=2
  opens vrserver
  (
    sleep 1.5
    cp "$held" "$BATS_TEST_TMPDIR/seen"
  ) &

  run -1 "$hyprland_watcher" "$main" "$left"

  assert_equal "$(cat "$BATS_TEST_TMPDIR/seen")" "$(cat "$main" "$left")"
}

@test "ignores vrserver opens queued while it waited for SteamVR to exit, and logs them" {
  export LAUNCHED=vrserver
  opens vrserver vrserver vrserver

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" "reload
reload"
  refute_output --partial "no vrserver process appeared"
  assert_output --partial "<4>steamvr-refresh-rates: ignored 2 vrserver opens queued during the session"
}

@test "keeps the VR layout when pgrep misses a vrserver that is still starting" {
  export LAUNCHED=vrserver RUNS_FOR=4 PGREP_MISS_ONCE=$held
  opens vrserver
  (
    sleep 3
    cp "$held" "$BATS_TEST_TMPDIR/seen"
  ) &

  run -1 "$hyprland_watcher" "$main"

  assert_output --partial "SteamVR reappeared"
  assert_equal "$(cat "$BATS_TEST_TMPDIR/seen")" "$(cat "$main")"
  assert_file_empty "$held"
}

@test "fills the fragment before its reload and empties it before the reload SDR game mode reacts to" {
  export LAUNCHED=vrserver
  opens vrserver

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$HELD_COMMANDS")" reload
}

@test "logs what ended the wait for SteamVR and what pgrep saw then" {
  export LAUNCHED=vrserver
  opens vrserver

  run -1 "$hyprland_watcher" "$main"

  assert_output --partial "steamvr-refresh-rates: SteamVR looked gone after pidwait -x vrserver returning 0; pgrep -a -x vrserver: status 1; pgrep -a -x vrcompositor: status 1"
}

@test "restores the declared modes at start when a previous run left VR layout in the fragment" {
  cp "$main" "$held"

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" reload
  assert_file_empty "$held"
}

@test "leaves an empty fragment when the restoring reload is rejected, so Hyprland's next reload restores" {
  cp "$main" "$held"
  export HYPRCTL_REPLY=busy

  run -1 "$hyprland_watcher" "$main"

  assert_file_empty "$held"
  assert_output --partial "hyprctl reload was rejected: busy"
  assert_output --partial "could not restore every monitor's declared mode"
}

@test "leaves the monitors alone and says so when the fragment cannot be written" {
  export LAUNCHED=vrserver
  opens vrserver
  mkdir "$held"

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" ""
  assert_output --partial "could not write the VR layout to $held"
}

@test "fails without restoring anything when SteamVR's directory cannot be watched" {
  export EXPECTED_BIN=/elsewhere

  run -1 "$hyprland_watcher" "$main"

  assert_output --partial "inotifywait: Couldn't watch"
  assert_output --partial "could not watch $BATS_TEST_TMPDIR/SteamVR/bin/linux64"
  assert_equal "$(cat "$COMMANDS")" ""
}

@test "only restores when SteamVR was already running as the watcher started" {
  echo vrcompositor >"$RUNNING"
  (
    sleep 1
    : >"$RUNNING"
  ) &

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" reload
}

@test "leaves the monitors alone when vrserver is opened but never runs" {
  opens vrserver

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" ""
  assert_output --partial "vrserver was opened but no vrserver process appeared"
}

@test "leaves the monitors alone when SteamVR opens its other files" {
  export LAUNCHED=vrcompositor
  opens vrcompositor vrclient.so

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" ""
}

@test "still restores when Hyprland rejects the reload that applies the VR layout" {
  export LAUNCHED=vrserver HYPRCTL_REPLY="invalid syntax"
  opens vrserver

  run -1 "$hyprland_watcher" "$main" "$left"

  assert_equal "$(cat "$COMMANDS")" "reload
reload"
  assert_output --partial "hyprctl reload was rejected: invalid syntax"
  refute_output --partial "SteamVR started — reloaded"
}

@test "fails with the path it read when no SteamVR runtime is registered" {
  rm "$XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"

  run -1 "$hyprland_watcher" "$main"

  assert_output --partial "no SteamVR runtime registered in $XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"
  assert_equal "$(cat "$COMMANDS")" ""
}
