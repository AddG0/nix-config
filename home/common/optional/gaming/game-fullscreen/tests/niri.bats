# The policy on the niri backend, fed event-stream lines on stdin, against a fake niri:
# `msg -j <windows|workspaces|outputs>` reads ./<that>.json, `msg action …` is appended to
# ./commands.log and fails when $NIRI_FAIL is set.
bats_require_minimum_version 1.5.0
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  cd "$BATS_TEST_TMPDIR" || return 1
  mkdir -p bin
  printf '#!%s\n%s\n' "$BASH" '
dir=$(dirname "$0")/..
[ "$1" = msg ] || exit 2
shift
if [ "$1" = -j ]; then cat "$dir/$2.json"; exit 0; fi
if [ "$1" = action ]; then
  shift
  echo "$*" >>"$dir/commands.log"
  if [ -n "${NIRI_FAIL:-}" ]; then echo "Error: $NIRI_FAIL" >&2; exit 1; fi
  echo Handled
fi' >bin/niri
  chmod +x bin/niri
  PATH=$BATS_TEST_TMPDIR/bin:$PATH
  : >commands.log
  export GAME_FULLSCREEN_SPLASH_SECONDS=1 GAME_CLASSES='(^(steam_app_[0-9]+)$)|(^(gamescope)$)'
  # DP-2 left of DP-3, both 3840x2160 logical; workspace 2 is on DP-2, 6 on DP-3.
  echo '{"DP-2": {"logical": {"width": 3840, "height": 2160}}, "DP-3": {"logical": {"width": 3840, "height": 2160}}}' >outputs.json
  echo '[{"id": 2, "output": "DP-2"}, {"id": 6, "output": "DP-3"}]' >workspaces.json
  echo '[]' >windows.json
}

# window <id> <app id> <title> <workspace id> <width> <height> <floating>: one window as niri lists it.
window() {
  jq -nc --argjson id "$1" --arg c "$2" --arg t "$3" --argjson ws "$4" --argjson w "$5" --argjson h "$6" --argjson f "$7" \
    '{id: $id, app_id: $c, title: $t, workspace_id: $ws, is_floating: $f, layout: {window_size: [$w, $h]}}'
}

shows() { printf '%s\n' "$@" | jq -s . >windows.json; }

# opened <window json>: the event niri sends when that window opens or changes.
opened() { jq -c '{WindowOpenedOrChanged: {window: .}}' <<<"$1"; }

# runs <events file>: the policy on those events, targeting ${target-DP-3}.
runs() {
  run bash -euo pipefail -c "cat $1 | bash -euo pipefail $niri_policy ${target-DP-3}"
}

@test "fullscreens Rocket League's game window and leaves its 800x450 pre-load window alone" {
  splash=$(window 1 steam_app_252950 'Rocket League' 6 800 450 true)
  game=$(window 2 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 6 1267 2102 false)
  shows "$splash"
  (
    sleep 0.4
    shows "$game"
  ) &

  run bash -euo pipefail -c "{ echo '$(opened "$splash")'; sleep 0.6; echo '$(opened "$game")'; } | bash -euo pipefail $niri_policy DP-3"

  assert_success
  assert_output --partial 'left it alone as a splash'
  assert_equal "$(cat commands.log)" "focus-window --id 2
fullscreen-window --id 2"
}

@test "acts once on a window niri reports again as it changes" {
  game=$(window 3 steam_app_387990 'Scrap Mechanic' 6 1268 2102 false)
  shows "$game"
  {
    opened "$game"
    opened "$game"
  } >events

  runs events

  assert_success
  assert_equal "$(grep -c fullscreen-window commands.log)" 1
}

@test "leaves a game window already covering its output, since niri's fullscreen action toggles" {
  game=$(window 4 gamescope 'R.E.P.O.' 6 3840 2160 false)
  shows "$game"
  opened "$game" >events

  runs events

  assert_success
  assert_equal "$(cat commands.log)" ""
}

@test "moves a game that opened on another monitor to the target first" {
  game=$(window 5 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 2 1267 2102 false)
  shows "$game"
  opened "$game" >events

  runs events

  assert_success
  assert_equal "$(cat commands.log)" "move-window-to-monitor --id 5 DP-3
focus-window --id 5
fullscreen-window --id 5"
}

@test "fullscreens a game where it opened when there is no target, as on a laptop" {
  game=$(window 6 steam_app_252950 'Rocket League (64-bit, DX11, Cooked)' 2 1267 2102 false)
  shows "$game"
  opened "$game" >events
  target=""

  runs events

  assert_success
  assert_equal "$(cat commands.log)" "focus-window --id 6
fullscreen-window --id 6"
}

@test "ignores events that are not about windows, and windows that are not games" {
  shows "$(window 7 org.mozilla.firefox Firefox 6 1000 800 false)"
  {
    echo '{"WorkspacesChanged": {"workspaces": []}}'
    opened "$(window 7 org.mozilla.firefox Firefox 6 1000 800 false)"
  } >events

  runs events

  assert_success
  assert_equal "$(cat commands.log)" ""
}

@test "reports an action niri refuses" {
  game=$(window 8 steam_app_387990 'Scrap Mechanic' 6 1268 2102 false)
  shows "$game"
  opened "$game" >events
  export NIRI_FAIL="window not found"

  runs events

  assert_success
  assert_output --partial "niri would not fullscreen window 8: Error: window not found"
  refute_output --partial "fullscreened"
}
