# shellcheck shell=bash
# game-fullscreen [OUTPUT]: reads the compositor's event stream on stdin and fullscreens each game window as it opens, on OUTPUT when given; a small floating window that closes within a few seconds is a splash and is left alone.
# The backend prepended by default.nix supplies opened_id, closed_id, window_state and fullscreen_on.
target=${1:-}
games=${GAME_CLASSES:?GAME_CLASSES must hold the regex that game window classes match}
# ARK: Survival Ascended's splash stays up 3.6–7.2 s, until its game window maps.
splash_seconds=${GAME_FULLSCREEN_SPLASH_SECONDS:-10}
# A floating window narrower than this share of its monitor may be a splash (Rocket League's is 800 px of 3840).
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

# A splash closes before the game's own window opens; one still open after splash_seconds is the game.
splash_closed() {
  # By the clock: each poll's hyprctl and jq make a count of sleeps run long.
  local deadline=$(($(date +%s%N) + splash_seconds * 1000000000))
  while [ "$(date +%s%N)" -lt "$deadline" ]; do
    sleep 0.1
    [ -n "$(window_state "$1")" ] || return 0
  done
  return 1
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
  if small_floating "$w" && splash_closed "$1"; then
    echo "game-fullscreen: $(describe "$w") closed within $splash_seconds s; left it alone as a splash"
    return 0
  fi
  w=$(window_state "$1")
  [ -n "$w" ] || return 0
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
  # Each window on its own, so a splash's wait never delays the next window.
  handle "$id" &
done
wait
