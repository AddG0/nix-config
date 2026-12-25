# shellcheck shell=bash
# game-fullscreen [OUTPUT]: reads the compositor's event stream on stdin and fullscreens each game window as it opens, on OUTPUT when given; a small floating window is a splash or launcher and is left alone.
# The backend prepended by default.nix supplies opened_id, closed_id, window_state and fullscreen_on.
target=${1:-}
games=${GAME_CLASSES:?GAME_CLASSES must hold the regex that game window classes match}
# A floating window narrower than this share of its monitor is a splash or launcher (Rocket League's splash is 800 px of 3840).
splash_fraction=0.6

describe() {
  jq -r '"\(.class) \"\(.title)\""' <<<"$1"
}

is_game() {
  jq -e --arg games "$games" '.class | test($games)' <<<"$1" >/dev/null
}

small_floating() {
  jq -e --argjson f "$splash_fraction" '.floating and .width < .output_width * $f' <<<"$1" >/dev/null
}

# handle <id>: one opened window, start to finish.
handle() {
  local w
  w=$(window_state "$1")
  [ -n "$w" ] && is_game "$w" || return 0
  # A window rule put it out of sight, as with the BepInEx console Lethal Company opens beside the game.
  if [ "$(jq .hidden <<<"$w")" = true ]; then
    echo "game-fullscreen: $(describe "$w") opened hidden; left it alone"
    return 0
  fi
  # Game windows open tiled, so this is a splash or a launcher waiting on Play (Cyberpunk's REDlauncher); the game opens its own window.
  if small_floating "$w"; then
    echo "game-fullscreen: $(describe "$w") opened small and floating; left it alone as a splash or launcher"
    return 0
  fi
  [ "$(jq .fullscreen <<<"$w")" = false ] || return 0
  if [ -n "$target" ] && [ "$(jq -r .output <<<"$w")" != "$target" ] && ! jq -e --arg t "$target" '.outputs | index($t)' <<<"$w" >/dev/null; then
    echo "game-fullscreen: $target is not connected; fullscreening $(describe "$w") where it opened" >&2
    fullscreen_on "$1" "" && echo "game-fullscreen: fullscreened $(describe "$w")"
    return 0
  fi
  fullscreen_on "$1" "$target" && echo "game-fullscreen: fullscreened $(describe "$w")${target:+ on $target}"
  return 0
}

declare -A seen=()
while IFS= read -r event; do
  id=$(closed_id "$event")
  if [ -n "$id" ]; then
    unset "seen[$id]"
    continue
  fi
  id=$(opened_id "$event")
  [ -n "$id" ] && [ -z "${seen[$id]:-}" ] || continue
  seen[$id]=1
  handle "$id"
done
