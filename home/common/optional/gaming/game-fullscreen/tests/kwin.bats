# The REAL KWin script in node against a fake KWin (./kwin-harness.js): each case lists the windows
# KWin adds, and the output is every action the script took, then every splash timer fired.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

# kwin <windows json> [target]: the script with Output=${target-DP-3} on screens DP-2 and DP-3.
kwin() {
  run node "$kwin_harness" "$kwin_script" "$(jq -nc --argjson windows "$1" --arg target "${2-DP-3}" \
    '{config: {Games: "(^(steam_app_[0-9]+)$)|(^(gamescope)$)", Output: $target, SplashSeconds: 3}, screens: ["DP-2", "DP-3"], windows: $windows}')"
}

@test "leaves Rocket League's pre-load window alone and fullscreens its game window once the wait shows it stayed" {
  # KWin has no tiling, so the game's 1267 px window is under the splash width too and waits out the same timer.
  kwin '[{"caption": "Rocket League", "resourceClass": "steam_app_252950", "width": 800, "output": "DP-3", "closesBeforeTimer": true},
         {"caption": "Rocket League (64-bit, DX11, Cooked)", "resourceClass": "steam_app_252950", "width": 1267, "output": "DP-3"}]'

  assert_success
  assert_output 'game-fullscreen: steam_app_252950 "Rocket League" closed within 3 s; left it alone as a splash
focus Rocket League (64-bit, DX11, Cooked)
fullscreen Rocket League (64-bit, DX11, Cooked)
game-fullscreen: fullscreened steam_app_252950 "Rocket League (64-bit, DX11, Cooked)"'
}

@test "fullscreens a game window as wide as the splash limit at once" {
  kwin '[{"caption": "Scrap Mechanic", "resourceClass": "steam_app_387990", "width": 3000, "output": "DP-3"}]'

  assert_success
  assert_output 'focus Scrap Mechanic
fullscreen Scrap Mechanic
game-fullscreen: fullscreened steam_app_387990 "Scrap Mechanic"'
}

@test "treats a small game window still open after the wait as the game" {
  kwin '[{"caption": "Scrap Mechanic", "resourceClass": "steam_app_387990", "width": 640, "output": "DP-3"}]'

  assert_success
  assert_line 'fullscreen Scrap Mechanic'
}

@test "leaves a game window that opened fullscreen" {
  kwin '[{"caption": "R.E.P.O.", "resourceClass": "gamescope", "width": 3840, "output": "DP-3", "fullScreen": true}]'

  assert_success
  assert_output ''
}

@test "moves a game that opened on another monitor to the target first" {
  kwin '[{"caption": "Rocket League (64-bit, DX11, Cooked)", "resourceClass": "steam_app_252950", "width": 1267, "output": "DP-2"}]'

  assert_success
  assert_line --index 0 'move Rocket League (64-bit, DX11, Cooked) DP-3'
  assert_line --index 2 'fullscreen Rocket League (64-bit, DX11, Cooked)'
}

@test "fullscreens a game where it opened when there is no target, as on a laptop" {
  kwin '[{"caption": "Rocket League (64-bit, DX11, Cooked)", "resourceClass": "steam_app_252950", "width": 1267, "output": "DP-2"}]' ""

  assert_success
  refute_output --partial 'move '
  assert_line 'fullscreen Rocket League (64-bit, DX11, Cooked)'
}

@test "fullscreens where the game opened, and says so, when the target is not connected" {
  kwin '[{"caption": "Scrap Mechanic", "resourceClass": "steam_app_387990", "width": 1268, "output": "DP-2"}]' HDMI-A-1

  assert_success
  assert_line --partial 'HDMI-A-1 is not connected'
  assert_line 'fullscreen Scrap Mechanic'
}

@test "leaves windows that are not games" {
  kwin '[{"caption": "Rocket League", "resourceClass": "steam", "width": 400, "output": "DP-3"},
         {"caption": "Firefox", "resourceClass": "firefox", "width": 1900, "output": "DP-3"}]'

  assert_success
  assert_output ''
}
