# The policy on the Hyprland backend, fed socket2 lines on stdin, against a fake hyprctl:
# `-j clients` and `-j monitors` read ./clients.json and ./monitors.json, `--batch` is
# appended to ./commands.log and answered `ok` per command, or $REJECT.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  cd "$BATS_TEST_TMPDIR" || return 1
  mkdir -p bin
  printf '#!%s\n%s\n' "$BASH" '
dir=$(dirname "$0")/..
if [ "$1" = -j ]; then cat "$dir/$2.json"; exit 0; fi
if [ "$1" = --batch ]; then
  echo "$2" >>"$dir/commands.log"
  IFS=";" read -ra cmds <<<"$2"
  for _ in "${cmds[@]}"; do echo "${REJECT:-ok}"; done
fi' >bin/hyprctl
  chmod +x bin/hyprctl
  PATH=$BATS_TEST_TMPDIR/bin:$PATH
  : >commands.log
  export GAME_CLASSES='(^(steam_app_[0-9]+)$)|(^(gamescope)$)'
  # DP-2 left of DP-3, both 3840 wide at scale 1; DP-3 shows workspace 6.
  echo '[{"id": 2, "name": "DP-2", "width": 3840, "scale": 1.0, "activeWorkspace": {"id": 2}},
         {"id": 3, "name": "DP-3", "width": 3840, "scale": 1.0, "activeWorkspace": {"id": 6}}]' >monitors.json
  echo '[]' >clients.json
}

# window <address> <class> <title> <monitor id> <width> <floating> [fullscreen state] [workspace name]: one window as hyprctl lists it.
window() {
  jq -nc --arg a "0x$1" --arg c "$2" --arg t "$3" --argjson m "$4" --argjson w "$5" --argjson f "$6" --argjson fs "${7:-0}" --arg ws "${8:-6}" \
    '{address: $a, class: $c, title: $t, monitor: $m, size: [$w, 2102], floating: $f, fullscreen: $fs, workspace: {name: $ws}}'
}

shows() { printf '%s\n' "$@" | jq -s . >clients.json; }

# opens <address>...: those windows' openwindow events, then the policy targeting ${target-DP-3}.
opens() {
  run bash -euo pipefail -c "printf 'openwindow>>%s,6,x,y\n' $* | bash -euo pipefail $hyprland_policy ${target-DP-3}"
}

@test "fullscreens Rocket League's game window and leaves its 800x450 pre-load window alone" {
  shows "$(window a1 steam_app_252950 'Rocket League' 3 800 true)"
  (
    sleep 0.4
    shows "$(window b2 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 3 1267 false)"
  ) &

  run bash -euo pipefail -c "{ echo 'openwindow>>a1,6,x,y'; sleep 0.6; echo 'openwindow>>b2,6,x,y'; } | bash -euo pipefail $hyprland_policy DP-3"

  assert_success
  assert_output --partial 'left it alone as a splash or launcher'
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xb2;dispatch focuswindow address:0xb2;dispatch fullscreen 0 set"
}

@test "leaves ARK's untitled splash alone though it outlives 4 s, and fullscreens the game window that replaces it" {
  shows "$(window a3 steam_app_2399830 '' 3 1202 true)"
  (
    sleep 4.5
    shows "$(window a3 steam_app_2399830 '' 3 1202 true)" "$(window b3 steam_app_2399830 'Ark: Survival Ascended (103.3.0)' 3 3840 false)"
    sleep 0.2
    shows "$(window b3 steam_app_2399830 'Ark: Survival Ascended (103.3.0)' 3 3840 false)"
  ) &

  run bash -euo pipefail -c "{ echo 'openwindow>>a3,6,x,y'; sleep 4.5; echo 'openwindow>>b3,6,x,y'; sleep 0.2; echo 'closewindow>>a3'; } | bash -euo pipefail $hyprland_policy DP-3"

  assert_success
  assert_output --partial 'steam_app_2399830 "" opened small and floating; left it alone as a splash or launcher'
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xb3;dispatch focuswindow address:0xb3;dispatch fullscreen 0 set"
}

@test "fullscreens Scrap Mechanic's only window, tiled when it opens" {
  shows "$(window c3 steam_app_387990 'Scrap Mechanic' 3 1268 false)"

  opens c3

  assert_success
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xc3;dispatch focuswindow address:0xc3;dispatch fullscreen 0 set"
}

@test "fullscreens a game that reuses the address of a window that closed, as Overwatch did" {
  shows "$(window a9 zenity ProtonFixes 3 340 true)"
  (
    sleep 0.4
    shows "$(window a9 steam_app_2357570 Overwatch 3 3840 true)"
  ) &

  run bash -euo pipefail -c "{ echo 'openwindow>>a9,6,zenity,ProtonFixes'; sleep 0.2; echo 'closewindow>>a9'; sleep 0.4; echo 'openwindow>>a9,6,steam_app_2357570,Overwatch'; } | bash -euo pipefail $hyprland_policy DP-3"

  assert_success
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xa9;dispatch focuswindow address:0xa9;dispatch fullscreen 0 set"
}

@test "fullscreens modded Lethal Company and leaves its BepInEx console on the special workspace" {
  shows "$(window c1 steam_app_1966720 'S:\\steamapps\\common\\Lethal Company\\Lethal Company.exe' 3 629 false 0 special:special)"
  (
    sleep 0.4
    shows "$(window c1 steam_app_1966720 'BepInEx 5.4.23.5 - Lethal Company' 3 629 false 0 special:special)" "$(window c2 steam_app_1966720 'Lethal Company' 3 1268 false)"
  ) &

  run bash -euo pipefail -c "{ echo 'openwindow>>c1,special:special,x,y'; sleep 0.6; echo 'openwindow>>c2,6,x,y'; } | bash -euo pipefail $hyprland_policy DP-3"

  assert_success
  assert_output --partial 'opened hidden; left it alone'
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xc2;dispatch focuswindow address:0xc2;dispatch fullscreen 0 set"
}

@test "fullscreens a game on a named workspace, which Hyprland also gives a negative id" {
  shows "$(window c4 steam_app_387990 'Scrap Mechanic' 3 1268 false 0 F3)"

  opens c4

  assert_success
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xc4;dispatch focuswindow address:0xc4;dispatch fullscreen 0 set"
}

@test "leaves Cyberpunk's REDlauncher alone while it waits on Play, and fullscreens the game window that follows" {
  shows "$(window d4 steam_app_1091500 REDlauncher 3 1280 true)"
  (
    sleep 2.3
    shows "$(window e4 steam_app_1091500 'Cyberpunk 2077 (C) 2020 by CD Projekt RED' 3 1268 false)"
  ) &

  run bash -euo pipefail -c "{ echo 'openwindow>>d4,6,x,y'; sleep 2; echo 'closewindow>>d4'; sleep 0.5; echo 'openwindow>>e4,6,x,y'; } | bash -euo pipefail $hyprland_policy DP-3"

  assert_success
  assert_output --partial 'steam_app_1091500 "REDlauncher" opened small and floating; left it alone as a splash or launcher'
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xe4;dispatch focuswindow address:0xe4;dispatch fullscreen 0 set"
}

@test "leaves a game window that opened fullscreen, as R.E.P.O.'s gamescope window does" {
  shows "$(window e5 gamescope REPO 3 3840 false 2)"

  opens e5

  assert_success
  assert_equal "$(cat commands.log)" ""
}

@test "moves a game that opened on another monitor to the target's shown workspace first" {
  shows "$(window f6 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 2 1267 false)"

  opens f6

  assert_success
  assert_equal "$(cat commands.log)" "dispatch movetoworkspacesilent 6,address:0xf6;dispatch settiled address:0xf6;dispatch focuswindow address:0xf6;dispatch fullscreen 0 set"
}

@test "fullscreens a game where it opened when there is no target, as on a laptop" {
  shows "$(window a7 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 2 1267 false)"
  target=""

  opens a7

  assert_success
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xa7;dispatch focuswindow address:0xa7;dispatch fullscreen 0 set"
}

@test "fullscreens where the game opened, and says so, when the target is not connected" {
  shows "$(window a8 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 2 1267 false)"
  target=HDMI-A-1

  opens a8

  assert_success
  assert_output --partial "HDMI-A-1 is not connected"
  assert_equal "$(cat commands.log)" "dispatch settiled address:0xa8;dispatch focuswindow address:0xa8;dispatch fullscreen 0 set"
}

@test "leaves windows that are not games" {
  shows "$(window a9 zenity 'Rocket League' 3 400 true)" "$(window b0 steam 'Rocket League' 3 400 true)"

  opens a9 b0

  assert_success
  assert_equal "$(cat commands.log)" ""
}

@test "reports a fullscreen Hyprland rejects" {
  shows "$(window b1 steam_app_387990 'Scrap Mechanic' 3 1268 false)"
  export REJECT="No such window found"

  opens b1

  assert_success
  assert_output --partial "Hyprland rejected fullscreening 0xb1: No such window found"
  refute_output --partial "fullscreened"
}
