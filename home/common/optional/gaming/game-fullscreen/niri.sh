# shellcheck shell=bash
# niri backend: events are `niri msg --json event-stream` lines, windows `niri msg -j windows`, actions `niri msg action` by window id.

# opened_id <event>: the window's id; niri reports opening and every later change alike, and the policy only acts on an id once.
opened_id() {
  jq -r '.WindowOpenedOrChanged.window.id // empty' <<<"$1" 2>/dev/null || true
}

# closed_id <event>: the window's id, for a WindowClosed event.
closed_id() {
  jq -r '.WindowClosed.id // empty' <<<"$1" 2>/dev/null || true
}

# window_state <id>: {class, title, floating, width, output, output_width, outputs, fullscreen, hidden}, or nothing once it has closed; niri hides no windows.
# niri reports no fullscreen flag, so a window covering its whole output counts as fullscreen.
window_state() {
  jq -c --argjson id "$1" --argjson workspaces "$(niri msg -j workspaces)" --argjson outputs "$(niri msg -j outputs)" '
    .[] | select(.id == $id) | .workspace_id as $ws
    | ($workspaces[] | select(.id == $ws) | .output) as $output
    | $outputs[$output].logical as $logical
    | {class: .app_id, title, floating: .is_floating, width: .layout.window_size[0], output: $output,
       output_width: $logical.width, outputs: ($outputs | keys),
       fullscreen: (.layout.window_size[0] >= $logical.width and .layout.window_size[1] >= $logical.height), hidden: false}' <<<"$(niri msg -j windows)"
}

# fullscreen_on <id> <output or empty>: moves the window to the output if it is elsewhere, then fullscreens it.
# niri's fullscreen-window toggles, so the policy only calls this for a window that is not fullscreen.
fullscreen_on() {
  local error
  if [ -n "$2" ] && [ "$(window_state "$1" | jq -r .output)" != "$2" ]; then
    error=$(niri msg action move-window-to-monitor --id "$1" "$2" 2>&1) || {
      echo "game-fullscreen: niri would not move window $1 to $2: $error" >&2
      return 1
    }
  fi
  if ! error=$(niri msg action focus-window --id "$1" 2>&1 && niri msg action fullscreen-window --id "$1" 2>&1); then
    echo "game-fullscreen: niri would not fullscreen window $1: $error" >&2
    return 1
  fi
}
