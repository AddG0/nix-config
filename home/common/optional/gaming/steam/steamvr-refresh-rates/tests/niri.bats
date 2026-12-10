# The REAL watcher with the niri backend, against stand-ins (see ./script.nix and ./_common.bash).
#   $NIRI_OUTPUTS   what `niri msg --json outputs` lists
#   $COMMANDS       every `niri msg output` request the watcher sent, one per line
#   $HELD_COMMANDS  the ones sent while the held marker existed

setup() {
  load "$common"
  held=$XDG_RUNTIME_DIR/steamvr-refresh-rates.held
  export NIRI_OUTPUTS=$BATS_TEST_TMPDIR/outputs
  outputs_with_modes '[3840, 2160, 239990], [3840, 2160, 143997], [3840, 2160, 60000], [1920, 1080, 144000]'
}

# outputs_with_modes '[WIDTH, HEIGHT, MILLIHERTZ], …' — the modes DP-3 and DP-2 list.
outputs_with_modes() {
  jq -n "{modes: [[$1][] | {width: .[0], height: .[1], refresh_rate: .[2]}]} as \$output | {\"DP-3\": \$output, \"DP-2\": \$output}" >"$NIRI_OUTPUTS"
}

main="DP-3 3840x2160 144"

@test "sets a monitor to its listed mode nearest the VR rate, and back to its size once SteamVR has exited" {
  export LAUNCHED=vrserver
  opens vrserver

  run -1 "$niri_watcher" "$main"

  assert_equal "$(cat "$COMMANDS")" "output DP-3 mode 3840x2160@143.997
output DP-3 mode 3840x2160"
  assert_equal "$(cat "$HELD_COMMANDS")" "output DP-3 mode 3840x2160@143.997"
  assert_file_not_exists "$held"
}

@test "leaves a monitor alone when niri lists no mode at its size" {
  outputs_with_modes '[2560, 1440, 143912]'
  export LAUNCHED=vrserver
  opens vrserver

  run -1 "$niri_watcher" "$main"

  assert_output --partial "found no 3840x2160 mode for DP-3 in niri's outputs"
  assert_equal "$(cat "$COMMANDS")" "output DP-3 mode 3840x2160"
}

@test "keeps the held marker when niri does not apply the restore, so the next start retries" {
  touch "$held"
  export NIRI_REPLY='"OutputWasMissing"'

  run -1 "$niri_watcher" "$main"

  assert_output --partial 'niri msg output DP-3 mode 3840x2160 was not applied: "OutputWasMissing"'
  assert_file_exists "$held"
}

@test "still tries every monitor, applying and restoring, when niri does not apply a request" {
  export LAUNCHED=vrserver NIRI_REPLY='"OutputWasMissing"'
  opens vrserver

  run -1 "$niri_watcher" "$main" "DP-2 3840x2160 144"

  assert_equal "$(wc -l <"$COMMANDS")" 4
  refute_output --partial "SteamVR started — set"
  assert_file_exists "$held"
}
