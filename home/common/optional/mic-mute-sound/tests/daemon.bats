# The REAL mic-mute-sound daemon against the fake wpctl, pactl and pw-play in ./script.nix.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
  export FIXTURE=$BATS_TEST_TMPDIR
  : >"$FIXTURE/played"
  muted="Volume: 1.00 [MUTED]"
  unmuted="Volume: 1.00"
}

# mic_goes_through <state>...: the first is what the daemon starts on, each later one arrives with an event.
mic_goes_through() {
  printf '%s\n' "$@" >"$FIXTURE/states"
  shift
  printf "Event 'change' on source #50\n%.0s" "$@" >"$FIXTURE/events"
  run "$micMuteSound"
  assert_success
  assert_equal "$(cat "$FIXTURE/states")" ""
}

assert_played() {
  assert_equal "$(cat "$FIXTURE/played")" "$1"
}

@test "plays the mute cue when the mic is muted" {
  mic_goes_through "34 $unmuted" "34 $muted"
  assert_played mute-cue
}

@test "plays the unmute cue when the mic is unmuted" {
  mic_goes_through "34 $muted" "34 $unmuted"
  assert_played unmute-cue
}

@test "stays silent when a muted mic appears after login" {
  mic_goes_through none "34 $muted"
  assert_played ""
}

@test "stays silent when a muted mic replaces an unmuted one as default" {
  mic_goes_through none "85 $unmuted" "34 $muted"
  assert_played ""
}

@test "stays silent when a muted mic goes away and comes back" {
  mic_goes_through "34 $muted" none "34 $muted"
  assert_played ""
}

@test "plays the cue for a mic that appeared after login" {
  mic_goes_through none "34 $muted" "34 $unmuted"
  assert_played unmute-cue
}
