# The REAL watcher with the Hyprland backend, against stand-ins (see ./script.nix and ./_common.bash).
#   $COMMANDS       every hyprctl command the watcher sent, one per line
#   $HELD_COMMANDS  the ones sent while the held marker existed

setup() {
  load "$common"
}

main=DP-3,3840x2160@144.0,3840x0,1.000000,transform,0,vrr,0,bitdepth,10,cm,hdr
left=DP-2,3840x2160@120.0,0x0,1.000000,transform,0,vrr,0,cm,auto

@test "lowers every monitor when vrserver starts, and reloads once SteamVR has exited" {
  export LAUNCHED="vrserver vrcompositor"
  opens vrclient.so vrserver

  run -1 "$hyprland_watcher" "$main" "$left"

  assert_equal "$(cat "$COMMANDS")" "$(printf 'keyword monitor %s\n' "$main" "$left")
dispatch event sdr-game-mode
reload"
  assert_file_not_exists "$held"
}

@test "marks the VR rates as held while SteamVR runs" {
  export LAUNCHED=vrserver RUNS_FOR=2
  opens vrserver
  (
    sleep 1.5
    [ -e "$held" ] && echo held >"$BATS_TEST_TMPDIR/seen"
  ) &

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$BATS_TEST_TMPDIR/seen")" held
}

@test "ignores vrserver opens queued while it waited for SteamVR to exit" {
  export LAUNCHED=vrserver
  opens vrserver vrserver vrserver

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" "keyword monitor $main
dispatch event sdr-game-mode
reload"
  refute_output --partial "no vrserver process appeared"
}

@test "holds the VR rates while applying them and clears the hold before the reload SDR game mode reacts to" {
  export LAUNCHED=vrserver
  opens vrserver

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$HELD_COMMANDS")" "keyword monitor $main
dispatch event sdr-game-mode"
}

@test "restores the declared modes at start when a previous run left the VR rates held" {
  touch "$held"

  run -1 "$hyprland_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" reload
  assert_file_not_exists "$held"
}

@test "keeps the held marker when the reload is rejected, so the next start retries" {
  touch "$held"
  export HYPRCTL_REPLY=busy

  run -1 "$hyprland_watcher" "$main"

  assert_file_exists "$held"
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

@test "still tries every monitor and the reload when Hyprland rejects a command" {
  export LAUNCHED=vrserver HYPRCTL_REPLY="invalid syntax"
  opens vrserver

  run -1 "$hyprland_watcher" "$main" "$left"

  assert_equal "$(wc -l <"$COMMANDS")" 4
  assert_output --partial "hyprctl keyword monitor $main was rejected: invalid syntax"
  assert_output --partial "hyprctl reload was rejected: invalid syntax"
}

@test "fails with the path it read when no SteamVR runtime is registered" {
  rm "$XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"

  run -1 "$hyprland_watcher" "$main"

  assert_output --partial "no SteamVR runtime registered in $XDG_CONFIG_HOME/openvr/openvrpaths.vrpath"
  assert_equal "$(cat "$COMMANDS")" ""
}
