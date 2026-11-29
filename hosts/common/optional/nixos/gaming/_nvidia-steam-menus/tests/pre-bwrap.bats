# Which Steams load the NVIDIA menu fix, by the gamescope (if any) above them in a fake /proc.

setup() {
  bats_load_library bats-support
  bats_load_library bats-assert
  export FAKE_PROC=$BATS_TEST_TMPDIR/proc
  unset LD_PRELOAD EGPU_TFP
}

@test "Steam under a gamescope on NVIDIA loads the menu fix" {
  run "$steamUnder" "gamescopereaper|gamescopereaper -- steam" "gamescope-wl|gamescope -O HDMI-A-1 --prefer-vk-device 10de:2c58 --steam -- steam"
  assert_success
  assert_output "LD_PRELOAD=$menuFix
EGPU_TFP=1"
}

@test "Steam under a gamescope on Intel starts without the menu fix" {
  run "$steamUnder" "gamescopereaper|gamescopereaper -- steam" "gamescope-wl|gamescope -O eDP-1 --prefer-vk-device 8086:b0a0 --steam -- steam"
  assert_success
  assert_output "LD_PRELOAD=
EGPU_TFP="
}

@test "desktop Steam with no gamescope above it starts without the menu fix" {
  run "$steamUnder" "uwsm-app|uwsm app -- steam" "Hyprland|Hyprland --watchdog-fd 4"
  assert_success
  assert_output "LD_PRELOAD=
EGPU_TFP="
}

@test "the menu fix goes in front of an LD_PRELOAD Steam already had" {
  export LD_PRELOAD=/lib/other.so
  run "$steamUnder" "gamescope-wl|gamescope --prefer-vk-device 10de:2c58 --steam -- steam"
  assert_success
  assert_line "LD_PRELOAD=$menuFix:/lib/other.so"
}

@test "an ancestor whose name holds spaces and parentheses does not stop the walk" {
  run "$steamUnder" "Web (Content) x|webcontent" "gamescope-wl|gamescope --prefer-vk-device 10de:2c58 --steam -- steam"
  assert_success
  assert_line "EGPU_TFP=1"
}
